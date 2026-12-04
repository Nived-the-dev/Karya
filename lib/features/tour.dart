import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'neo.dart';

class KaryaTourScreen extends StatelessWidget {
  const KaryaTourScreen({super.key});
  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Welcome'),actions:[TextButton(onPressed:()=>context.pop(),child:const Text('Skip'))]),
    body:SafeArea(child:ScreenBody(children:[
      const Headline('A little less to carry.','Kārya keeps everyday tasks and routines in one quiet place.'),
      const ListTile(contentPadding:EdgeInsets.zero,leading:Icon(Icons.today_outlined),
        title:Text('Start with Today'),subtitle:Text('See what is due, then check off a task or habit.')),
      const ListTile(contentPadding:EdgeInsets.zero,leading:Icon(Icons.add_circle_outline),
        title:Text('Capture first, organise later'),subtitle:Text('A title is enough. Dates, subjects and reminders are optional.')),
      const ListTile(contentPadding:EdgeInsets.zero,leading:Icon(Icons.edit_note_outlined),
        title:Text('Keep a thought'),subtitle:Text('Write in Ideas or use Brain Dump in the toolbar to review task suggestions.')),
      const SizedBox(height:24),
      const Text('Offline. No ads. No account. Export a backup in Settings to keep a copy of your data.'),
      const SizedBox(height:24),
      NeoButton(label:'Get started',icon:Icons.arrow_forward,onPressed:()=>context.pop()),
    ])));
}
