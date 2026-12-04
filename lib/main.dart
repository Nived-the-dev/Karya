import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/appearance.dart';
import 'core/state.dart';
import 'core/notifications.dart';
import 'features/screens.dart';
import 'features/ideas.dart';
import 'features/tour.dart';
import 'features/tasks.dart';
import 'features/habits.dart';
import 'features/neo.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try { await Reminders.instance.initialize(); } catch (_) { /* Show reminder status in the app. */ }
  runApp(const ProviderScope(child:KaryaApp()));
}
final tabRequest=ValueNotifier<int>(0);
void selectKaryaTab(int index) { if(tabRequest.value==index) tabRequest.value=-1; tabRequest.value=index; }
final router=GoRouter(routes:[
  GoRoute(path:'/',builder:(_,__)=>const AppScaffold()),
  GoRoute(path:'/chat',builder:(_,__)=>const ChatScreen()),
  GoRoute(path:'/settings',builder:(_,__)=>const SettingsScreen()),
  GoRoute(path:'/tour',builder:(_,__)=>const KaryaTourScreen()),
]);
class KaryaApp extends ConsumerWidget {
  const KaryaApp({super.key});
  @override
  Widget build(BuildContext context,WidgetRef ref) {
    final mode=ref.watch(themeProvider).value ?? 'system';
    final style=ref.watch(personalityProvider).value ?? 0;
    return MaterialApp.router(title:'Kārya',debugShowCheckedModeBanner:false,
      theme:neoTheme(false,style),darkTheme:neoTheme(true,style),
      themeMode:switch(mode){'light'=>ThemeMode.light,'dark'=>ThemeMode.dark,_=>ThemeMode.system},routerConfig:router);
  }
}
class AppScaffold extends ConsumerStatefulWidget {
  const AppScaffold({super.key});
  @override
  ConsumerState<AppScaffold> createState()=>_AppScaffoldState();
}
class _AppScaffoldState extends ConsumerState<AppScaffold> with WidgetsBindingObserver {
  final controller=PageController();
  Timer? midnight;
  int page=0;
  static const labels=['Today','Tasks','Habits','Ideas','Progress'];
  static const icons=[Icons.today_outlined,Icons.check_circle_outline,Icons.repeat_rounded,Icons.lightbulb_outline,Icons.insights_outlined];
  @override
  void initState() {
    super.initState(); WidgetsBinding.instance.addObserver(this); tabRequest.addListener(onRequestedTab);
    Reminders.instance.openPayload.addListener(openReminder); armMidnight();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prefs=await SharedPreferences.getInstance(); if(!mounted) return;
      if(!(prefs.getBool('tour_seen') ?? false)) { await context.push('/tour'); await prefs.setBool('tour_seen',true); }
      if(mounted) openReminder();
    });
  }
  void armMidnight() {
    midnight?.cancel(); final now=DateTime.now();
    midnight=Timer(DateTime(now.year,now.month,now.day+1).difference(now)+const Duration(seconds:1),(){
      if(mounted) { unawaited(ref.read(appProvider.notifier).refresh()); armMidnight(); }
    });
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if(state==AppLifecycleState.resumed) { unawaited(ref.read(appProvider.notifier).refresh()); armMidnight(); }
  }
  bool openingReminder=false;
  Future<void> openReminder() async {
    final payload=Reminders.instance.openPayload.value;
    if(payload==null || openingReminder || !mounted) return;
    openingReminder=true;
    try {
      final data=await ref.read(appProvider.future);
      if(!mounted) return;
      final parts=payload.split(':'); final id=int.tryParse(parts.last);
      Reminders.instance.openPayload.value=null;
      if(parts.first=='task') {
        final found=data.tasks.where((t)=>t.id==id);
        if(found.isEmpty) { toast(context,'This task is no longer available.'); return; }
        selectTab(1); await showTaskDetails(context,ref,found.first);
      } else if(parts.first=='habit') {
        final found=data.habits.where((h)=>h.id==id);
        if(found.isEmpty) { toast(context,'This habit is no longer available.'); return; }
        selectTab(2); await showHabitEditor(context,ref,habit:found.first);
      }
    } catch (_) { if(mounted) toast(context,'Could not open the reminder. Please try the task or habit list.'); }
    finally { openingReminder=false; }
  }
  @override
  void dispose() { midnight?.cancel(); WidgetsBinding.instance.removeObserver(this);
    tabRequest.removeListener(onRequestedTab); Reminders.instance.openPayload.removeListener(openReminder); controller.dispose(); super.dispose(); }
  void onRequestedTab()=>selectTab(tabRequest.value);
  void selectTab(int next) {
    if(next<0 || next>=labels.length || !controller.hasClients) return;
    if(ref.read(hapticsProvider).value ?? true) HapticFeedback.selectionClick();
    final reduce=(ref.read(reduceMotionProvider).value ?? false) || MediaQuery.disableAnimationsOf(context);
    if(reduce) { controller.jumpToPage(next); } else { controller.animateToPage(next,duration:const Duration(milliseconds:200),curve:Curves.easeOut); }
  }
  @override
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:const Text('Kārya'),actions:[
      IconButton(tooltip:'Brain Dump',onPressed:()=>context.push('/chat'),icon:const Icon(Icons.edit_note_outlined)),
      IconButton(tooltip:'Settings',onPressed:()=>context.push('/settings'),icon:const Icon(Icons.settings_outlined))]),
    body:Column(children:[
      ValueListenableBuilder<String?>(valueListenable:Reminders.instance.failure,
        builder:(context,message,_)=>message==null ? const SizedBox.shrink() : MaterialBanner(
          content:Text(message),actions:[TextButton(onPressed:()=>context.push('/settings'),child:const Text('Review'))])),
      Expanded(child:PageView(controller:controller,onPageChanged:(v)=>setState(()=>page=v),
        children:const [HomeScreen(),TasksScreen(),HabitsScreen(),IdeasScreen(),ProgressScreen()]))]),
    bottomNavigationBar:NavigationBar(selectedIndex:page,onDestinationSelected:selectTab,
      destinations:[for(var i=0;i<labels.length;i++) NavigationDestination(
        key:Key(i==0 ? 'nav_home' : 'nav_${labels[i].toLowerCase()}'),icon:Icon(icons[i]),label:labels[i])]),
  );
}
