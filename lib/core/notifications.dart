import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'models.dart';

class ReminderPlan {
  const ReminderPlan(this.id,this.title,this.body,this.at,this.payload,{this.weekly=false});
  final int id;
  final String title,body,payload;
  final tz.TZDateTime at;
  final bool weekly;
  String get fingerprint=>jsonEncode([title,body,at.toIso8601String(),at.location.name,payload,weekly]);
}
/// Pure planning makes weekday, time-zone and past-time behavior testable.
List<ReminderPlan> planReminders(AppData data,tz.TZDateTime now) {
  final plans=<ReminderPlan>[];
  for(final task in data.tasks) {
    if(task.completed || task.reminderAt==null)continue;
    final date=DateTime.tryParse(task.reminderAt!);
    if(date==null)continue;
    final at=tz.TZDateTime(now.location,date.year,date.month,date.day,date.hour,date.minute);
    if(!at.isAfter(now))continue;
    plans.add(ReminderPlan(task.id*2,'Task reminder',task.title,at,'task:${task.id}'));
  }
  for(final h in data.habits.where((h)=>!h.archived && h.reminder!=null)) {
    final parts=h.reminder!.split(':');if(parts.length!=2)continue;
    final hour=int.tryParse(parts[0]),minute=int.tryParse(parts[1]);
    if(hour==null || minute==null || hour<0 || hour>23 || minute<0 || minute>59)continue;
    for(var weekday=1;weekday<=7;weekday++) {
      final offset=(weekday-now.weekday+7)%7;
      var at=tz.TZDateTime(now.location,now.year,now.month,now.day+offset,hour,minute);
      if(!at.isAfter(now))at=tz.TZDateTime(now.location,now.year,now.month,now.day+offset+7,hour,minute);
      if(!h.scheduledOn(at))continue;
      plans.add(ReminderPlan(h.id*14+weekday*2-1,'Habit reminder',h.name,at,'habit:${h.id}',weekly:true));
    }
  }
  return plans;
}
class Reminders {
  Reminders._();
  static final instance=Reminders._();
  final plugin=FlutterLocalNotificationsPlugin();
  final openPayload=ValueNotifier<String?>(null);
  final failure=ValueNotifier<String?>(null);
  final Map<int,String> _fingerprints={};
  Future<void> _tail=Future.value();
  bool ready=false;
  static const details=NotificationDetails(android:AndroidNotificationDetails(
    'karya_reminders','Kārya reminders',channelDescription:'Upcoming tasks and habits',
    importance:Importance.defaultImportance,visibility:NotificationVisibility.private));
  Future<void> initialize() async {
    tz.initializeTimeZones();await updateLocalTimezone();
    await plugin.initialize(settings:const InitializationSettings(android:AndroidInitializationSettings('notification_icon')),
      onDidReceiveNotificationResponse:(response){openPayload.value=response.payload;});
    final launch=await plugin.getNotificationAppLaunchDetails();
    if(launch?.didNotificationLaunchApp ?? false)openPayload.value=launch?.notificationResponse?.payload;
    ready=true;
  }
  Future<void> updateLocalTimezone() async {
    final zone=await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
  }
  Future<bool> requestPermission() async {
    if(!ready){try{await initialize();}catch(_){return false;}}
    return await plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission() ?? false;
  }
  Future<bool> enabled() async=>(await SharedPreferences.getInstance()).getBool('notifications') ?? false;
  Future<void> sync(AppData data) {
    final next=_tail.then((_)=>_sync(data));
    _tail=next.catchError((Object _){});
    return next;
  }
  Future<void> _sync(AppData data) async {
    final on=await enabled();
    if(!ready && !on)return;
    try {
      if(!ready)await initialize();
      final android=plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if(on && await android?.areNotificationsEnabled()==false)throw StateError('Permission disabled');
      if(on)await updateLocalTimezone();
      final plans=on ? planReminders(data,tz.TZDateTime.now(tz.local)) : <ReminderPlan>[];
      final desired={for(final p in plans)p.id:p};
      final pending=await plugin.pendingNotificationRequests();
      final ids=pending.map((p)=>p.id).toSet();
      final errors=<Object>[];
      for(final p in pending) {
        if(!desired.containsKey(p.id)) {
          try{await plugin.cancel(id:p.id);_fingerprints.remove(p.id);}catch(e){errors.add(e);}
        }
      }
      for(final p in plans) {
        if(ids.contains(p.id) && _fingerprints[p.id]==p.fingerprint)continue;
        try {
          await plugin.zonedSchedule(id:p.id,title:p.title,body:p.body,scheduledDate:p.at,
            notificationDetails:details,androidScheduleMode:AndroidScheduleMode.inexactAllowWhileIdle,
            matchDateTimeComponents:p.weekly ? DateTimeComponents.dayOfWeekAndTime : null,payload:p.payload);
          _fingerprints[p.id]=p.fingerprint;
        }catch(e){errors.add(e);}
      }
      if(errors.isNotEmpty)throw StateError('Some reminders could not be updated');
      failure.value=null;
    }catch(_){
      failure.value='Your data is saved, but reminders need attention. Review notification settings and retry.';
      rethrow;
    }
  }
}
