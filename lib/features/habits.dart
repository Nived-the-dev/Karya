import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/models.dart';
import '../core/state.dart';
import 'neo.dart';

class HabitsScreen extends ConsumerStatefulWidget {
  const HabitsScreen({super.key});
  @override
  ConsumerState<HabitsScreen> createState()=>_HabitsScreenState();
}
class _HabitsScreenState extends ConsumerState<HabitsScreen> with AutomaticKeepAliveClientMixin<HabitsScreen>{
  @override
  bool get wantKeepAlive=>true;
  DateTime? chosen; bool archived=false;
  @override
  Widget build(BuildContext context){super.build(context);final selected=chosen ?? dayOnly(DateTime.now());
    return ref.watch(appProvider).when(loading:()=>const Center(child:CircularProgressIndicator()),
      error:(_,__)=>Center(child:TextButton(onPressed:()=>ref.invalidate(appProvider),child:const Text('Could not load habits. Retry'))),
      data:(data){final scheduled=data.habits.where((h)=>h.scheduledOn(selected)).toList();
        final others=data.habits.where((h)=>archived ? h.archived : !h.archived && !h.scheduledOn(selected)).toList();
        final completed=scheduled.where((h)=>h.doneOn(selected)).length;
        return ScreenBody(children:[const Headline('Habits','Small steps, at your own pace.'),
          Row(children:[Expanded(child:TextButton.icon(icon:const Icon(Icons.calendar_today_outlined,size:18),
            label:Text(DateFormat('EEE, d MMM').format(selected)),onPressed:()async{
              final d=await showDatePicker(context:context,initialDate:selected,firstDate:DateTime(2020),lastDate:dayOnly(DateTime.now()));
              if(d!=null && mounted)setState(()=>chosen=d); })),
            if(chosen!=null)TextButton(onPressed:()=>setState(()=>chosen=null),child:const Text('Today'))]),
          const SizedBox(height:12),NeoButton(label:'Add habit',icon:Icons.add,onPressed:()=>showHabitEditor(context,ref)),
          SectionHeading('$completed of ${scheduled.length} complete'),
          if(scheduled.isEmpty)const EmptyState('No habits scheduled','Choose another date or create a habit.',icon:Icons.repeat),
          for(final h in scheduled)HabitRow(habit:h,day:selected),
          ExpansionTile(tilePadding:EdgeInsets.zero,title:Text(archived ? 'Archived habits' : 'Other habits'),
            children:[for(final h in others)ListTile(title:Text(h.name),subtitle:Text(h.archived ? 'Archived' : 'Not scheduled on this date'),
              trailing:const Icon(Icons.chevron_right),onTap:()=>showHabitEditor(context,ref,habit:h)),
              TextButton(onPressed:()=>setState(()=>archived=!archived),child:Text(archived ? 'Show active habits' : 'Show archived habits'))]),
        ]);
      });}
}
class HabitRow extends ConsumerStatefulWidget{
  const HabitRow({super.key,required this.habit,required this.day});final Habit habit;final DateTime day;
  @override
  ConsumerState<HabitRow> createState()=>_HabitRowState();
}
class _HabitRowState extends ConsumerState<HabitRow>{bool busy=false;
  @override
  Widget build(BuildContext context){final h=widget.habit;
    return Padding(padding:const EdgeInsets.only(bottom:2),child:Material(color:Theme.of(context).colorScheme.surface,
      borderRadius:BorderRadius.circular(12),child:ListTile(
        leading:Checkbox(semanticLabel:'Complete ${h.name}',value:h.doneOn(widget.day),onChanged:busy ? null : (v)async{
          setState(()=>busy=true);try{await ref.read(appProvider.notifier).change((db)=>db.setHabitDone(h,widget.day,v ?? false));}
          catch(_){if(context.mounted)toast(context,'Could not update habit. Try again.');}finally{if(mounted)setState(()=>busy=false);}}),
        title:Text(h.name),subtitle:h.description.isEmpty ? null : Text(h.description,maxLines:2,overflow:TextOverflow.ellipsis),
        trailing:IconButton(tooltip:'Edit ${h.name}',icon:const Icon(Icons.more_horiz),onPressed:()=>showHabitEditor(context,ref,habit:h)))));
  }
}

Future<void> showHabitEditor(
  BuildContext context,
  WidgetRef ref, {
  Habit? habit,
}) async => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _HabitEditor(habit: habit),
);

class _HabitEditor extends ConsumerStatefulWidget {
  const _HabitEditor({this.habit});
  final Habit? habit;
  @override
  ConsumerState<_HabitEditor> createState() => _HabitEditorState();
}

class _HabitEditorState extends ConsumerState<_HabitEditor> {
  late final name = TextEditingController(text: widget.habit?.name ?? '');
  late final description = TextEditingController(
    text: widget.habit?.description ?? '',
  );
  late int days = widget.habit == null
      ? 127
      : (widget.habit!.revisions.isEmpty
            ? 127
            : widget.habit!.revisions.last.days);
  late int color = widget.habit?.color ?? 1, icon = widget.habit?.icon ?? 0;
  TimeOfDay? reminder;
  bool saving = false;
  @override
  void initState() {
    super.initState();
    final bits = widget.habit?.reminder?.split(':');
    if (bits != null && bits.length == 2)
      reminder = TimeOfDay(
        hour: int.parse(bits[0]),
        minute: int.parse(bits[1]),
      );
    if (widget.habit == null)
      SharedPreferences.getInstance().then((prefs) {
        if (mounted &&
            reminder == null &&
            (prefs.getBool('default_habit_reminders') ?? false))
          setState(() => reminder = const TimeOfDay(hour: 18, minute: 0));
      });
  }

  @override
  void dispose() {
    name.dispose();
    description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        8,
        18,
        MediaQuery.viewInsetsOf(context).bottom + 22,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.habit == null ? 'New habit' : 'Edit habit',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: name,
              maxLength: 150,
              decoration: const InputDecoration(labelText: 'Habit name *'),
            ),
            TextField(
              controller: description,
              decoration: const InputDecoration(
                labelText: 'Description (optional)',
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Repeat on',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            Wrap(
              spacing: 7,
              children: [
                for (var i = 0; i < 7; i++)
                  FilterChip(
                    label: Text(['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][i]),
                    tooltip: ['Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday'][i],
                    selected: (days & (1 << i)) != 0,
                    onSelected: (v) => setState(
                      () => days = v ? days | (1 << i) : days & ~(1 << i),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Color',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            Wrap(
              children: [
                for (var i = 0; i < palette.length; i++)
                  IconButton(
                    tooltip: ['Yellow','Pink','Green','Purple','Blue'][i],
                    style: IconButton.styleFrom(backgroundColor: colorFor(i), foregroundColor: Colors.black),
                    onPressed: () => setState(() => color = i),
                    icon: Icon(
                      color == i ? Icons.check : Icons.circle,
                      color: null,
                    ),
                  ),
              ],
            ),
            const Text(
              'Icon',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            Wrap(
              children: [
                for (var i = 0; i < icons.length; i++)
                  IconButton(
                    style: IconButton.styleFrom(
                      backgroundColor: icon == i ? colorFor(3) : null,
                      foregroundColor: icon == i ? Colors.black : null,
                    ),
                    tooltip: ['Book','Code','Science','Art','Mindfulness','Star','Energy','Nature'][i],
                    icon: Icon(iconFor(i)),
                    onPressed: () => setState(() => icon = i),
                  ),
              ],
            ),
            ListTile(
              leading: const Icon(Icons.notifications_none),
              title: Text(
                reminder == null
                    ? 'Set optional reminder'
                    : reminder!.format(context),
              ),
              trailing: IconButton(
                onPressed: () => setState(() => reminder = null),
                icon: const Icon(Icons.clear),
              ),
              onTap: () async {
                final t = await showTimePicker(
                  context: context,
                  initialTime: reminder ?? const TimeOfDay(hour: 18, minute: 0),
                );
                if (t != null) setState(() => reminder = t);
              },
            ),
            FilledButton(
              // Saving the routine is independent of Android permission.
              onPressed: saving
                  ? null
                  : () async {
                      if (days == 0 || name.text.trim().isEmpty) {
                        toast(
                          context,
                          'Add a name and select at least one day.',
                        );
                        return;
                      }
                      setState(() => saving = true);
                      try {
                        await ref
                            .read(appProvider.notifier)
                            .change(
                              (db) => db.saveHabit(
                                id: widget.habit?.id,
                                name: name.text,
                                description: description.text,
                                days: days,
                                color: color,
                                icon: icon,
                                reminder: reminder == null
                                    ? null
                                    : '${reminder!.hour.toString().padLeft(2, '0')}:${reminder!.minute.toString().padLeft(2, '0')}',
                              ),
                            );
                        if (context.mounted) Navigator.pop(context);
                      } catch (e) {
                        if (context.mounted)
                          toast(context, 'Could not save: $e');
                      } finally {
                        if (mounted) setState(() => saving = false);
                      }
                    },
              child: const Text('Save habit'),
            ),
            if (widget.habit != null) ...[
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: () async {
                  await ref
                      .read(appProvider.notifier)
                      .change(
                        (db) => db.archiveHabit(
                          widget.habit!.id,
                          !widget.habit!.archived,
                        ),
                      );
                  if (context.mounted) Navigator.pop(context);
                },
                icon: const Icon(Icons.archive_outlined),
                label: Text(widget.habit!.archived ? 'RESTORE' : 'ARCHIVE'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  if (!await confirmDelete(context, 'habit')) return;
                  await ref
                      .read(appProvider.notifier)
                      .change((db) => db.deleteHabit(widget.habit!.id));
                  if (context.mounted) Navigator.pop(context);
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete habit'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
