import 'dart:convert';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:karya_app/core/database.dart';
import 'package:karya_app/core/models.dart';
import 'package:karya_app/core/notifications.dart';
import 'package:karya_app/core/state.dart';
import 'package:karya_app/core/appearance.dart';
import 'package:karya_app/features/home.dart';
import 'package:karya_app/features/ideas.dart';
import 'package:karya_app/features/progress.dart';

class FailingIdeasDatabase extends KaryaDatabase {
  FailingIdeasDatabase():super.test(NativeDatabase.memory());
  @override
  Future<int> saveIdea({int? id,required String text,bool pinned=false}) async => throw StateError('Storage unavailable');
}

void main(){
  setUp(()=>SharedPreferences.setMockInitialValues({'tour_seen':true}));
  testWidgets('Progress exposes a valid numeric percentage to accessibility',(tester)async{
    final semantics=tester.ensureSemantics();
    try {
    final db=KaryaDatabase.test(NativeDatabase.memory());addTearDown(db.close);
    await db.saveHabit(name:'Read',days:127);
    final container=ProviderContainer(overrides:[dbProvider.overrideWithValue(db)]);
    await tester.runAsync(()=>container.read(appProvider.future));
    await tester.pumpWidget(UncontrolledProviderScope(container:container,child:const MaterialApp(home:Scaffold(body:ProgressScreen()))));
    await tester.pumpAndSettle();
    final bar=tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(bar.value,0);expect(bar.semanticsValue,isNull);
    expect(tester.takeException(),isNull);
    await tester.pumpWidget(const SizedBox());container.dispose();
    } finally { semantics.dispose(); }
  });
  test('duplicate preserves a valid maximum-length task title',()async{
    final db=KaryaDatabase.test(NativeDatabase.memory());addTearDown(db.close);
    await db.saveTask(title:'x'*180);final t=(await db.snapshot()).tasks.single;
    await db.duplicateTask(t);final copied=(await db.snapshot()).tasks.first;
    expect(copied.title.length,180);expect(copied.title.endsWith(' (copy)'),isTrue);
  });
  test('version one migration preserves records and creates ideas',()async{
    final db=KaryaDatabase.test(NativeDatabase.memory(setup:(raw){
      for(final sql in KaryaDatabase.schema.skip(1)){raw.execute(sql);}
      raw.execute("INSERT INTO tasks(title,priority,created_at) VALUES('Keep me','medium','2026-01-01T12:00:00')");
      raw.execute('PRAGMA user_version=1');
    }));addTearDown(db.close);
    expect((await db.snapshot()).tasks.single.title,'Keep me');
    await db.saveIdea(text:'New schema works');expect((await db.snapshot()).notes.single.text,'New schema works');
  });
  test('backup roundtrip restores relationships and history',()async{
    final db=KaryaDatabase.test(NativeDatabase.memory());addTearDown(db.close);
    final subject=await db.saveSubject(name:'Math',color:0,icon:0);
    final task=await db.saveTask(title:'Read',subjectId:subject);await db.addSubtask(task,'Chapter one');
    await db.saveHabit(name:'Walk',days:127);var data=await db.snapshot();
    await db.setHabitDone(data.habits.single,DateTime.now(),true);await db.saveIdea(text:'A thought');
    final backup=await db.exportBackup();await db.clearAll();await db.restoreBackup(backup);data=await db.snapshot();
    expect(data.tasks.single.subjectId,data.subjects.single.id);expect(data.tasks.single.subtasks.single.title,'Chapter one');
    expect(data.habits.single.logs.length,1);expect(data.notes.single.text,'A thought');
  });
  test('invalid foreign keys roll back the entire restore',()async{
    final db=KaryaDatabase.test(NativeDatabase.memory());addTearDown(db.close);
    await db.saveTask(title:'Original');final backup=jsonDecode(await db.exportBackup()) as Map<String,dynamic>;
    backup['tables']['tasks'][0]['subject_id']=999;
    await expectLater(db.restoreBackup(jsonEncode(backup)),throwsA(anything));
    expect((await db.snapshot()).tasks.single.title,'Original');
  });
  test('reminder planning skips past and completed tasks, separates IDs',(){
    tzdata.initializeTimeZones();final location=tz.getLocation('Asia/Kolkata');final now=tz.TZDateTime(location,2026,12,4,12);
    final tasks=[Task(id:1,title:'Future',createdAt:'2026-12-01',reminderAt:'2026-12-04T13:00:00'),
      Task(id:2,title:'Past',createdAt:'2026-12-01',reminderAt:'2026-12-04T11:00:00'),
      Task(id:3,title:'Done',createdAt:'2026-12-01',reminderAt:'2026-12-04T14:00:00',completedAt:'2026-12-04T10:00:00')];
    final habit=Habit(id:1,name:'Read',createdDay:'2026-12-01',reminder:'18:00',revisions:[ScheduleRevision('2026-12-01',weekdayFlag(DateTime.friday))]);
    final plans=planReminders(AppData(tasks,[],[habit]),now);
    expect(plans.length,2);expect(plans.map((p)=>p.id).toSet().length,2);
    expect(plans.singleWhere((p)=>p.weekly).at.weekday,DateTime.friday);
    expect(plans.every((p)=>p.at.isAfter(now)),isTrue);
    expect(plans.first.at.location.name,'Asia/Kolkata');
  });
  testWidgets('Back immediately after typing flushes the idea', (tester)async{
    final db=KaryaDatabase.test(NativeDatabase.memory());addTearDown(db.close);
    await tester.pumpWidget(ProviderScope(overrides:[dbProvider.overrideWithValue(db)],child:MaterialApp(
      home:Builder(builder:(context)=>Scaffold(body:TextButton(onPressed:()=>showIdeaEditor(context),child:const Text('Open')))))));
    await tester.tap(find.text('Open'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'Keep the last keystroke');
    await tester.binding.handlePopRoute();await tester.pumpAndSettle();
    expect((await db.snapshot()).notes.single.text,'Keep the last keystroke');
    expect(find.text('Done'),findsNothing);
  });
  testWidgets('failed autosave keeps the editor and text available',(tester)async{
    final db=FailingIdeasDatabase();addTearDown(db.close);
    await tester.pumpWidget(ProviderScope(overrides:[dbProvider.overrideWithValue(db)],child:MaterialApp(
      home:Builder(builder:(context)=>Scaffold(body:TextButton(onPressed:()=>showIdeaEditor(context),child:const Text('Open')))))));
    await tester.tap(find.text('Open'));await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField),'Still here');
    await tester.ensureVisible(find.text('Done'));await tester.tap(find.text('Done'));await tester.pumpAndSettle();
    expect(find.text('Done'),findsOneWidget);expect(find.text('Still here'),findsOneWidget);
    // Remove the widget without an unhandled pending debounce timer.
    await tester.pumpWidget(const SizedBox());await tester.pumpAndSettle();
  });
  testWidgets('Today supports a narrow screen and large text',(tester)async{
    tester.view.physicalSize=const Size(320,800);tester.view.devicePixelRatio=1;
    addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    final db=KaryaDatabase.test(NativeDatabase.memory());addTearDown(db.close);
    await db.saveTask(title:'Review a long assignment title',dueAt:'${dayKey(DateTime.now())}T23:59:00');
    await tester.pumpWidget(ProviderScope(overrides:[dbProvider.overrideWithValue(db)],child:MaterialApp(theme:neoTheme(false,0),
      home:MediaQuery(data:const MediaQueryData(textScaler:TextScaler.linear(2)),child:const Scaffold(body:HomeScreen())))));
    await tester.pumpAndSettle();expect(tester.takeException(),isNull);expect(find.text('Today'),findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
