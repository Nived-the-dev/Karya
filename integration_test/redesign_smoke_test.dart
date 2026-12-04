import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:karya_app/main.dart';
import 'package:karya_app/core/database.dart';
import 'package:karya_app/core/state.dart';
import 'package:karya_app/core/models.dart';
import 'package:karya_app/core/notifications.dart';

void main(){
  final binding=IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('daily planning smoke flow and screen captures',(tester)async{
    final semantics=tester.ensureSemantics();
    try {
    final prefs=await SharedPreferences.getInstance();await prefs.clear();await prefs.setBool('tour_seen',true);
    await Reminders.instance.initialize();
    final db=KaryaDatabase();await db.clearAll();
    final math=await db.saveSubject(name:'Mathematics',color:0,icon:0);
    final science=await db.saveSubject(name:'Science',color:2,icon:2);
    final today=dayKey(DateTime.now());
    await db.saveTask(title:'Review quadratic equations',subjectId:math,dueAt:'${today}T18:00:00');
    await db.saveTask(title:'Finish the lab notes',subjectId:science,dueAt:'${today}T20:00:00');
    await db.saveTask(title:'Read the next chapter');
    await db.saveHabit(name:'Read for 15 minutes',days:127);
    await db.saveHabit(name:'Take a short walk',days:127);
    await db.saveIdea(text:'Try a shorter study session with a proper break.');
    final container=ProviderContainer(overrides:[dbProvider.overrideWithValue(db)]);
    await tester.pumpWidget(UncontrolledProviderScope(container:container,child:const KaryaApp()));
    await tester.pumpAndSettle();
    await binding.convertFlutterSurfaceToImage();await tester.pumpAndSettle();
    await binding.takeScreenshot('01-today');
    expect(find.text('Review quadratic equations'),findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Complete Review quadratic equations'));await tester.pumpAndSettle();
    expect((await db.snapshot()).tasks.where((t)=>t.title=='Review quadratic equations').single.completed,isTrue);
    for(final tab in ['tasks','habits','ideas','progress']){
      await tester.tap(find.byKey(Key('nav_$tab')));await tester.pumpAndSettle();
      expect(tester.takeException(),isNull);await binding.takeScreenshot('02-$tab');
    }
    await tester.tap(find.byKey(const Key('nav_ideas')));await tester.pumpAndSettle();
    await tester.tap(find.text('New idea'));await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField,'Write a thought to keep for later'),'Saved from Android smoke test');
    await tester.ensureVisible(find.text('Done'));await tester.tap(find.text('Done'));await tester.pumpAndSettle();
    expect((await db.snapshot()).notes.any((n)=>n.text=='Saved from Android smoke test'),isTrue);
    await container.read(themeProvider.notifier).setTheme('dark');
    await tester.tap(find.byKey(const Key('nav_home')));await tester.pumpAndSettle();
    await binding.takeScreenshot('03-today-dark');
    await tester.tap(find.byTooltip('Settings'));await tester.pumpAndSettle();
    await binding.takeScreenshot('04-settings');
    expect(find.text('Export backup'),findsOneWidget);
    await tester.pumpWidget(const SizedBox());container.dispose();await db.close();
    } finally { semantics.dispose(); }
  });
}
