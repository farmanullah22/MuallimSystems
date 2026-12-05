import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../shared/widgets/muallim_gold_button.dart';

class ProfileScreen extends StatefulWidget { const ProfileScreen({super.key}); @override State<ProfileScreen> createState()=>_ProfileScreenState(); }
class _ProfileScreenState extends State<ProfileScreen> {
  final _name = TextEditingController(text:'Muallim Owner');
  final _email = TextEditingController(text:'owner@muallimgroup.com');
  final _phone = TextEditingController(text:'+353 00 000 0000');
  @override void dispose(){_name.dispose();_email.dispose();_phone.dispose();super.dispose();}
  @override Widget build(BuildContext context){
    return Scaffold(appBar: AppBar(title: const Text('Owner Profile')), body: ListView(padding: const EdgeInsets.all(AppSpacing.screenPadding), children:[
      Center(child: CircleAvatar(radius:44, backgroundColor: AppColors.primaryGold.withValues(alpha:0.15), child: const Text('MO', style: TextStyle(color: AppColors.primaryGold, fontSize: 28, fontWeight: FontWeight.w700)))),
      const SizedBox(height:24),
      TextField(controller:_name, decoration: const InputDecoration(labelText:'Full Name')),
      const SizedBox(height:12),
      TextField(controller:_email, decoration: const InputDecoration(labelText:'Email')),
      const SizedBox(height:12),
      TextField(controller:_phone, decoration: const InputDecoration(labelText:'Phone')),
      const SizedBox(height:24),
      MuallimGoldButton(label:'Save Profile', onPressed: ()=>ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved.')))),
    ]));
  }
}
