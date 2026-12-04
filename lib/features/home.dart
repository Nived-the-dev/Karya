import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../core/models.dart';
import '../core/state.dart';
import '../main.dart';
import 'neo.dart';
import 'tasks.dart';
import 'habits.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context,WidgetRef ref)=>ref.watch(appProvider).when(
    loading:()=>const Center(child:CircularProgressIndicator()),
    error:(_,__)=>Center(child:TextButton(onPressed:()=>ref.invalidate(appProvider),child:const Text('Could not load Today. Retry'))),
    data:(data) {
      final now=DateTime.now();
      final today=data.tasks.where((t)=>!t.completed && t.dueDay==dayKey(now)).toList();
      final overdue=data.tasks.where((t)=>t.overdue).toList();
      final habits=data.habits.where((h)=>h.scheduledOn(now)).toList();
      return ScreenBody(children:[
        Headline('Today',DateFormat('EEEE, d MMMM').format(now)),
        NeoButton(label:'Add task',icon:Icons.add,onPressed:(){taskSubjectTarget.value=null;showTaskEditor(context,ref);}),
        if(overdue.isNotEmpty)...[
          SectionHeading('Overdue · ${overdue.length}'),
          for(final t in overdue.take(3)) TaskRow(task:t),
          if(overdue.length>3) TextButton(onPressed:()=>selectKaryaTab(1),child:Text('View all ${overdue.length} overdue tasks'))],
        SectionHeading('Due today',action:TextButton(onPressed:()=>selectKaryaTab(1),child:const Text('All tasks'))),
        if(today.isEmpty) const EmptyState('Nothing due today','Add a task, or choose something from your task list.',icon:Icons.check_circle_outline),
        for(final t in today) TaskRow(task:t),
        SectionHeading('Today’s habits',action:TextButton(onPressed:()=>selectKaryaTab(2),child:const Text('All habits'))),
        if(habits.isEmpty) const EmptyState('Room for a small routine','Create a habit when you’re ready.',icon:Icons.repeat),
        for(final h in habits) HabitRow(habit:h,day:dayOnly(now)),
        const SizedBox(height:16),
        ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.folder_outlined),
          title:const Text('Subjects'),subtitle:Text('${data.subjects.length} subjects'),
          trailing:const Icon(Icons.chevron_right),onTap:()=>showSubjects(context,ref,data)),
      ]);
    });
}
