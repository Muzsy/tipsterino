import 'package:web/web.dart' as web;

bool isInstalledPage() =>
    web.window.matchMedia('(display-mode: standalone)').matches;
