import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../core/models.dart';
import '../core/state.dart';
import 'neo.dart';

class ProgressScreen extends ConsumerStatefulWidget{
  const ProgressScreen({super.key});
  @override
  ConsumerState<ProgressScreen> createState()=>_ProgressScreenState();
}
class _ProgressScreenState extends ConsumerState<ProgressScreen>{
  DateTime? selected;
  @override
  Widget build(BuildContext context)=>ref.watch(appProvider).when(
    loading:()=>const Center(child:CircularProgressIndicator()),
    error:(_,__)=>Center(child:TextButton(onPressed:()=>ref.invalidate(appProvider),child:const Text('Could not load progress. Retry'))),
    data:(data){final now=DateTime.now();final days=List.generate(7,(i)=>DateTime(now.year,now.month,now.day-6+i));
      final stats=days.map((d)=>statsFor(data.habits,d)).toList();final complete=stats.fold(0,(v,s)=>v+s.completed);
      final scheduled=stats.fold(0,(v,s)=>v+s.scheduled);
      final tasks=data.tasks.where((t)=>t.completedAt!=null && t.completedAt!.compareTo(dayKey(days.first))>=0).length;
      final day=selected ?? dayOnly(now);final dayStats=statsFor(data.habits,day);
      return ScreenBody(children:[const Headline('Progress','A record of what you’ve done.'),
        Text('Last 7 days',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:12),
        NeoCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('$tasks tasks completed',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:8),
          Text('$complete of $scheduled scheduled habit check-ins'),const SizedBox(height:16),
          if(scheduled>0)LinearProgressIndicator(value:complete/scheduled,semanticsLabel:'Habit completion over the last seven days',semanticsValue:'${(complete/scheduled*100).round()} percent'),
        ])),
        const SectionHeading('Daily habit check-ins'),
        for(var i=0;i<days.length;i++)ListTile(contentPadding:EdgeInsets.zero,
          title:Text(DateFormat('EEE, d MMM').format(days[i])),
          trailing:Text('${stats[i].completed} / ${stats[i].scheduled}'),onTap:()=>setState(()=>selected=days[i])),
        const SectionHeading('Explore history'),
        OutlinedButton.icon(icon:const Icon(Icons.calendar_month_outlined),label:Text(DateFormat('d MMMM yyyy').format(day)),
          onPressed:()async{final d=await showDatePicker(context:context,initialDate:day,firstDate:DateTime(2020),lastDate:dayOnly(now));
            if(d!=null && mounted)setState(()=>selected=d);}),
        const SizedBox(height:16),Text('${dayStats.completed} of ${dayStats.scheduled} habits completed'),
        for(final h in data.habits.where((h)=>h.scheduledOn(day)))ListTile(contentPadding:EdgeInsets.zero,
          leading:Icon(h.doneOn(day) ? Icons.check_circle : Icons.circle_outlined),title:Text(h.name),
          trailing:Text(h.doneOn(day) ? 'Done' : 'Not completed')),
      ]);
    });
}
