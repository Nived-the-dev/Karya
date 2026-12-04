import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/appearance.dart';
import '../core/notifications.dart';
import '../core/backup.dart';
import '../core/state.dart';
import 'neo.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState()=>_SettingsScreenState();
}
class _SettingsScreenState extends ConsumerState<SettingsScreen>{
  bool notifications=false,defaultTask=false,defaultHabit=false,busy=false;
  @override
  void initState(){super.initState();load();}
  Future<void> load()async{final p=await SharedPreferences.getInstance();if(mounted)setState((){
    notifications=p.getBool('notifications') ?? false;defaultTask=p.getBool('default_task_reminders') ?? false;defaultHabit=p.getBool('default_habit_reminders') ?? false;});}
  Future<void> preference(String key,bool value)async{
    try{await (await SharedPreferences.getInstance()).setBool(key,value);await load();}
    catch(_){if(mounted)toast(context,'Could not save preference. Try again.');}
  }
  Future<void> toggle(bool value)async{
    if(busy)return;setState(()=>busy=true);
    try{
      if(value && !await Reminders.instance.requestPermission()){if(mounted)toast(context,'Allow notifications in Android settings, then try again.');return;}
      await preference('notifications',value);
      await Reminders.instance.sync(await ref.read(dbProvider).snapshot());
    }catch(_){if(mounted)toast(context,'Reminders could not be updated. Check Android notification settings and retry.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> export()async{
    setState(()=>busy=true);
    try{
      final saved=await BackupFiles.save(await ref.read(appProvider.notifier).change((db)=>db.exportBackup()));
      if(mounted && saved)toast(context,'Backup saved to your selected location.');
    }catch(_){if(mounted)toast(context,'Could not save backup. Check the selected location and try again.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> restore()async{
    setState(()=>busy=true);
    try{
      final source=await BackupFiles.open();if(source==null || !mounted)return;
      final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
        title:const Text('Replace data from backup?'),
        content:const Text('This replaces all current tasks, ideas, subjects and habit history. Export a backup first if you want to keep your current data. Appearance and reminder preferences stay unchanged.'),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Replace and restore'))]));
      if(ok!=true)return;
      await ref.read(appProvider.notifier).change((db)=>db.restoreBackup(source));
      if(mounted)toast(context,'Backup restored.');
    }catch(_){if(mounted)toast(context,'Could not restore this backup. Your existing data has been kept.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> clear()async{
    final ok=await confirmDelete(context,'all app data');if(!ok || !mounted)return;
    setState(()=>busy=true);
    try{
      await ref.read(appProvider.notifier).change((db)=>db.clearAll());
      await (await SharedPreferences.getInstance()).clear();
      try{await Reminders.instance.sync(await ref.read(dbProvider).snapshot());}catch(_){}
      ref.invalidate(themeProvider);ref.invalidate(personalityProvider);ref.invalidate(hapticsProvider);ref.invalidate(reduceMotionProvider);
      await load();if(mounted)toast(context,'Local records and preferences deleted. Exported backup files are unchanged.');
    }catch(_){if(mounted)toast(context,'Could not finish deleting all data. Please retry.');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<void> openLink(String value)async{
    try{if(!await launchUrl(Uri.parse(value),mode:LaunchMode.externalApplication) && mounted)toast(context,'Could not open the link.');}
    catch(_){if(mounted)toast(context,'Could not open the link.');}
  }
  @override
  Widget build(BuildContext context){
    final mode=ref.watch(themeProvider).value ?? 'system';
    final personality=ref.watch(personalityProvider).value ?? 0;
    return Scaffold(appBar:AppBar(title:const Text('Settings')),body:ScreenBody(children:[
      const SectionHeading('Appearance'),
      DropdownButtonFormField<int>(key:ValueKey(personality),initialValue:personality,
        decoration:const InputDecoration(labelText:'Accent'),
        items:[for(var i=0;i<themeNames.length;i++)DropdownMenuItem(value:i,child:Text(themeNames[i]))],
        onChanged:(v){if(v!=null)ref.read(personalityProvider.notifier).setPersonality(v);}),
      const SizedBox(height:16),
      Wrap(spacing:8,children:[for(final m in ['system','light','dark'])ChoiceChip(
        label:Text(m[0].toUpperCase()+m.substring(1)),selected:mode==m,onSelected:(_)=>ref.read(themeProvider.notifier).setTheme(m))]),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Haptic feedback'),
        value:ref.watch(hapticsProvider).value ?? true,onChanged:(v)=>ref.read(hapticsProvider.notifier).setEnabled(v)),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Reduce animations'),
        subtitle:const Text('System reduced-motion settings are also respected.'),
        value:ref.watch(reduceMotionProvider).value ?? false,onChanged:(v)=>ref.read(reduceMotionProvider.notifier).setEnabled(v)),
      const SectionHeading('Reminders'),
      SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Allow reminders'),
        subtitle:const Text('Local Android notifications. Delivery time can vary.'),
        value:notifications,onChanged:busy ? null : toggle),
      if(notifications)...[
        SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('New tasks: one hour before due'),
          value:defaultTask,onChanged:busy ? null : (v)=>preference('default_task_reminders',v)),
        SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('New habits: 6 PM'),
          value:defaultHabit,onChanged:busy ? null : (v)=>preference('default_habit_reminders',v))],
      ValueListenableBuilder<String?>(valueListenable:Reminders.instance.failure,builder:(context,message,_)=>message==null ? const SizedBox.shrink() :
        ListTile(contentPadding:EdgeInsets.zero,title:Text(message),trailing:TextButton(onPressed:busy ? null : ()=>toggle(notifications),child:const Text('Retry')))),
      const SectionHeading('Your data'),
      const Text('Data stays on this device unless you export it. A backup contains readable personal data; choose a location you trust. Backups include records and history, not app preferences.'),
      const SizedBox(height:12),
      OutlinedButton.icon(onPressed:busy ? null : export,icon:const Icon(Icons.save_alt),label:const Text('Export backup')),
      OutlinedButton.icon(onPressed:busy ? null : restore,icon:const Icon(Icons.restore),label:const Text('Restore backup')),
      const SectionHeading('Help and about'),
      ListTile(contentPadding:EdgeInsets.zero,title:const Text('Quick tour'),trailing:const Icon(Icons.chevron_right),onTap:()=>context.push('/tour')),
      ExpansionTile(tilePadding:EdgeInsets.zero,title:const Text('About Kārya'),children:[
        const Padding(padding:EdgeInsets.symmetric(vertical:12),child:Text('Less organising. More doing.\n\nI built Kārya to make everyday tasks easier to manage. Offline, no ads, no account.\n\n— Nived Chandrasudan')),
        ListTile(title:const Text('GitHub project'),onTap:()=>openLink('https://github.com/Nived-the-dev/Karya')),
        ListTile(title:const Text('LinkedIn · Nived'),onTap:()=>openLink('https://www.linkedin.com/in/nived-chandrasudan-8a454b434/'))]),
      ListTile(contentPadding:EdgeInsets.zero,title:const Text('Privacy'),onTap:()=>showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
        title:const Text('Privacy'),content:const SingleChildScrollView(child:Text(privacyText)),
        actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Close'))]))),
      ListTile(contentPadding:EdgeInsets.zero,title:const Text('Open-source licenses'),onTap:()=>showLicensePage(context:context,applicationName:'Kārya')),
      const Divider(),ListTile(contentPadding:EdgeInsets.zero,title:Text('Delete all app data',style:TextStyle(color:Theme.of(context).colorScheme.error)),
        subtitle:const Text('Permanently delete records and preferences on this device.'),onTap:busy ? null : clear),
      if(busy)const LinearProgressIndicator(),
    ]));
  }
}
const privacyText='''Kārya stores tasks, subjects, ideas and habit history in a local SQLite database. Preferences are stored on this device. There are no accounts, advertisements, analytics or remote AI calls.
Local Android notifications are optional. Android automatic cloud backup and device-transfer backup are disabled.
You can export a readable backup file to a location you choose through Android’s document picker, including a cloud provider if you select one. That provider’s privacy policy applies. Kārya does not upload backups automatically.
Delete in-app data in Settings. Exported files remain wherever you saved them and must be deleted separately. External links open only when tapped.
Publisher support contact and a hosted privacy policy must be confirmed before store release.''';
