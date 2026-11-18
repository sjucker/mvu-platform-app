import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mvu_platform/constants.dart';
import 'package:mvu_platform/page/change_password_page.dart';
import 'package:mvu_platform/page/konzerte_page.dart';
import 'package:mvu_platform/page/repertoire_page.dart';
import 'package:mvu_platform/service/dark_theme.dart';
import 'package:mvu_platform/service/preference_service.dart';
import 'package:mvu_platform/widget/version_number.dart';
import 'package:provider/provider.dart';

class MvuNavigationDrawer extends StatefulWidget {
  const MvuNavigationDrawer({super.key});

  @override
  State<StatefulWidget> createState() {
    return _MvuNavigationDrawerState();
  }
}

class _MvuNavigationDrawerState extends State<MvuNavigationDrawer> {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;

  late bool _darkTheme = false;

  @override
  void initState() {
    super.initState();
    isDarkTheme().then((value) {
      setState(() {
        _darkTheme = value;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeNotifier = Provider.of<ThemeNotifier>(context);
    return Drawer(
      child: ListView(
        padding: .zero,
        children: <Widget>[
          const DrawerHeader(
            decoration: BoxDecoration(color: mvuRed),
            child: Text('Musikverein Harmonie Urdorf', style: TextStyle(color: Colors.white, fontSize: 24)),
          ),
          SwitchListTile(
            title: const Text('Dark Theme'),
            secondary: _darkTheme ? const Icon(Icons.lightbulb_outlined) : const Icon(Icons.lightbulb),
            value: _darkTheme,
            onChanged: (bool value) {
              setState(() {
                _darkTheme = value;
              });
              themeNotifier.switchTheme();
              setDarkTheme(value);
            },
          ),
          ListTile(
            leading: const Icon(Icons.calendar_month),
            title: const Text('Absenzen'),
            onTap: () {
              // the Absenzen page is the root route below the auth StreamBuilder in main.dart
              Navigator.pop(context); // close the drawer, popUntil alone keeps it open on the root route
              Navigator.popUntil(context, (route) => route.isFirst);
            },
          ),
          ListTile(
            leading: const Icon(Icons.queue_music),
            title: const Text('Konzerte'),
            onTap: () {
              _openTopLevel(context, const KonzertePage());
            },
          ),
          ListTile(
            leading: const Icon(Icons.list),
            title: const Text('Repertoire'),
            onTap: () {
              _openTopLevel(context, const RepertoirePage());
            },
          ),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Passwort ändern'),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const ChangePasswordPage()));
            },
          ),
          ListTile(
            trailing: const Icon(Icons.exit_to_app),
            title: const Text('Logout'),
            onTap: () {
              // main.dart also returns to the root route on every sign-out
              Navigator.popUntil(context, (route) => route.isFirst);
              _firebaseAuth.signOut();
            },
          ),
          const ListTile(title: VersionNumber()),
        ],
      ),
    );
  }

  /// Replaces whatever is above the root route, so drawer pages do not pile up on the stack.
  void _openTopLevel(BuildContext context, Widget page) {
    Navigator.pop(context); // close the drawer
    Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (context) => page), (route) => route.isFirst);
  }
}
