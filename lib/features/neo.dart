import 'package:flutter/material.dart';
import '../core/appearance.dart';

Color themeColor(BuildContext context, int index) {
  final c = look(context);
  return index.isEven ? c.secondary : c.tertiary;
}
class NeoCard extends StatelessWidget {
  const NeoCard({super.key,required this.child,this.color,
    this.padding=const EdgeInsets.all(16),this.onTap});
  final Widget child;
  final Color? color;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final c=look(context);
    // Tinted surfaces use the theme's text color in light and dark appearances.
    return Padding(padding:const EdgeInsets.only(bottom:12),child:Material(
      color:color ?? c.paper,borderRadius:BorderRadius.circular(16),
      child:InkWell(onTap:onTap,borderRadius:BorderRadius.circular(16),
        child:Padding(padding:padding,child:child))));
  }
}
class NeoButton extends StatelessWidget {
  const NeoButton({super.key,required this.label,required this.onPressed,this.icon,this.color});
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;
  @override
  Widget build(BuildContext context) => Padding(padding:const EdgeInsets.only(bottom:12),
    child:color == null ? FilledButton(onPressed:onPressed,child:_content())
      : OutlinedButton(onPressed:onPressed,child:_content()));
  Widget _content() => Row(mainAxisSize:MainAxisSize.min,mainAxisAlignment:MainAxisAlignment.center,
    children:[if(icon!=null)...[Icon(icon,size:20),const SizedBox(width:8)],
      Flexible(child:Text(label,textAlign:TextAlign.center))]);
}
class ScreenBody extends StatelessWidget {
  const ScreenBody({super.key,required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder:(context,box)=>Align(
    alignment:Alignment.topCenter,child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:720),
      child:ListView.builder(padding:const EdgeInsets.fromLTRB(20,20,20,28),
        itemCount:children.length,itemBuilder:(_,i)=>children[i]))));
}
class Headline extends StatelessWidget {
  const Headline(this.heading,this.subtitle,{super.key});
  final String heading,subtitle;
  @override
  Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.only(bottom:24),
    child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text(heading,style:Theme.of(context).textTheme.headlineLarge),
      if(subtitle.isNotEmpty)...[const SizedBox(height:6),Text(subtitle,style:TextStyle(color:look(context).muted))]]));
}
class EmptyState extends StatelessWidget {
  const EmptyState(this.title,this.subtitle,{super.key,this.icon=Icons.inbox_outlined});
  final String title,subtitle;
  final IconData icon;
  @override
  Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.symmetric(vertical:24),
    child:Column(children:[Icon(icon,size:32,color:look(context).muted),const SizedBox(height:12),
      Text(title,textAlign:TextAlign.center,style:Theme.of(context).textTheme.titleMedium),
      const SizedBox(height:6),Text(subtitle,textAlign:TextAlign.center,style:TextStyle(color:look(context).muted))]));
}
class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title,{super.key,this.action});
  final String title;
  final Widget? action;
  @override
  Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.only(top:16,bottom:12),
    child:Row(children:[Expanded(child:Text(title,style:Theme.of(context).textTheme.titleLarge)),if(action!=null) action!]));
}
Future<bool> confirmDelete(BuildContext context,String what) async => await showDialog<bool>(
  context:context,builder:(ctx)=>AlertDialog(title:Text('Delete $what?'),
    content:const Text('This permanently deletes the selected item and its history.'),actions:[
      TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
      TextButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Delete'))])) ?? false;
void toast(BuildContext context,String text)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(text)));
