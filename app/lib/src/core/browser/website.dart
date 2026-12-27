/// The website this page was loaded from. Outside a browser there is none.
library;

export 'website_none.dart' if (dart.library.js_interop) 'website_web.dart';
