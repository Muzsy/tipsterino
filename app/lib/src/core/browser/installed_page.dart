/// Whether this is the website opened from an icon of the home screen, without
/// the frame of the browser.
library;

export 'installed_page_none.dart'
    if (dart.library.js_interop) 'installed_page_web.dart';
