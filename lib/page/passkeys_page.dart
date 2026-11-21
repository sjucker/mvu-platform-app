import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mvu_platform/dto/passkey.dart';
import 'package:mvu_platform/service/passkey_service.dart';
import 'package:mvu_platform/widget/navigation_drawer.dart';
import 'package:passkeys/types.dart';

class PasskeysPage extends StatefulWidget {
  const PasskeysPage({super.key});

  @override
  State<PasskeysPage> createState() => _PasskeysPageState();
}

class _PasskeysPageState extends State<PasskeysPage> {
  final DateFormat _dateFormat = DateFormat('dd.MM.yyyy');

  late Future<List<Passkey>> futurePasskeys;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    futurePasskeys = getPasskeys();
  }

  void _reload() {
    if (!mounted) {
      return;
    }
    setState(() {
      futurePasskeys = getPasskeys();
    });
  }

  Future<void> _runExclusive(Future<void> Function() action) async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _add() => _runExclusive(() async {
    try {
      await registerPasskey();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Passkey wurde hinzugefügt')));
      }
      _reload();
    } on PasskeyAuthCancelledException {
      // dismissed by the user
    } on ExcludeCredentialsCanNotBeRegisteredException {
      _showError('Auf diesem Gerät ist bereits ein Passkey vorhanden');
    } catch (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, reason: 'passkey registration failed');
      _showError('Passkey konnte nicht hinzugefügt werden');
    }
  });

  Future<void> _delete(Passkey passkey, {required bool isLast}) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Passkey löschen?'),
        content: Text(
          isLast
              ? 'Das ist dein letzter Passkey. Danach kannst du dich nur noch mit deinem Passwort anmelden.'
              : 'Der Passkey "${passkey.name}" kann danach nicht mehr zum Anmelden verwendet werden.',
        ),
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Abbrechen')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Löschen')),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    await _runExclusive(() async {
      try {
        await deletePasskey(passkey.id);
        _reload();
      } catch (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, reason: 'passkey deletion failed');
        _showError('Passkey konnte nicht gelöscht werden');
      }
    });
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: Colors.redAccent, content: Text(message)));
    }
  }

  String _subtitle(Passkey passkey) {
    final created = 'erstellt am ${_dateFormat.format(passkey.createdAt)}';
    return passkey.lastUsedAt != null ? '$created, zuletzt verwendet am ${_dateFormat.format(passkey.lastUsedAt!)}' : created;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Passkeys')),
      body: Container(
        padding: const .all(16),
        child: FutureBuilder(
          future: futurePasskeys,
          builder: (context, snapshot) {
            if (snapshot.hasData) {
              final passkeys = snapshot.requireData;
              return ListView(
                children: <Widget>[
                  const Padding(
                    padding: .only(bottom: 16),
                    child: Text('Mit einem Passkey meldest du dich ohne Passwort an, z.B. mit Face ID oder Fingerabdruck.'),
                  ),
                  ...passkeys.map(
                    (passkey) => ListTile(
                      leading: const Icon(Icons.key),
                      title: Text(passkey.name),
                      subtitle: Text(_subtitle(passkey)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Löschen',
                        onPressed: _busy ? null : () => _delete(passkey, isLast: passkeys.length == 1),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const .only(top: 16),
                    child: OutlinedButton.icon(icon: const Icon(Icons.add), label: const Text('Passkey hinzufügen'), onPressed: _busy ? null : _add),
                  ),
                ],
              );
            } else if (snapshot.hasError) {
              return Text('${snapshot.error}');
            }
            return const Center(child: CircularProgressIndicator());
          },
        ),
      ),
      drawer: const MvuNavigationDrawer(),
    );
  }
}
