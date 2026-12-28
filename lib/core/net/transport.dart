import 'dart:convert';

import 'package:dio/dio.dart';

import '../session/session_store.dart';
import '../usage/models.dart';

class TransportResponse {
  const TransportResponse({
    required this.status,
    required this.body,
    this.contentType,
    this.setCookies = const [],
    this.cfMitigated = false,
  });

  final int status;
  final String body;
  final String? contentType;
  final List<String> setCookies;
  final bool cfMitigated;

  bool get looksLikeHtml =>
      (contentType ?? '').contains('text/html') || body.trimLeft().startsWith('<');

  /// Classifies non-2xx responses (TRD §4.5) and decodes JSON bodies.
  dynamic jsonOrThrow() {
    if (status == 401) throw const FetchException(FetchError.unauthorized, 'HTTP 401');
    if (status == 403) {
      final bot = cfMitigated ||
          (looksLikeHtml &&
              (body.contains('cf-') ||
                  body.contains('challenge-platform') ||
                  body.contains('Just a moment')));
      throw FetchException(bot ? FetchError.blockedByBot : FetchError.unauthorized, 'HTTP 403');
    }
    if (status == 404) throw const FetchException(FetchError.endpointChanged, '404');
    if (status == 429 || status >= 500) {
      throw FetchException(FetchError.network, 'HTTP $status');
    }
    if (status < 200 || status >= 300) {
      throw FetchException(FetchError.unknown, 'HTTP $status');
    }
    if (looksLikeHtml) {
      // A 200 with an HTML page is usually a bot check or a login redirect.
      throw const FetchException(FetchError.blockedByBot, 'html');
    }
    try {
      return jsonDecode(body);
    } catch (_) {
      throw const FetchException(FetchError.endpointChanged, 'not json');
    }
  }
}

/// How requests reach the service. HTTP works in the background; the WebView
/// transport (foreground only) is the fallback when a bot check blocks HTTP.
abstract class Transport {
  Future<TransportResponse> get(Uri url, SessionData session, {Map<String, String>? headers});
}

class HttpTransport implements Transport {
  HttpTransport([Dio? dio])
      : _dio = dio ??
            Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 20),
              sendTimeout: const Duration(seconds: 15),
              responseType: ResponseType.plain,
              followRedirects: false,
              validateStatus: (_) => true,
            ));

  final Dio _dio;

  @override
  Future<TransportResponse> get(Uri url, SessionData session, {Map<String, String>? headers}) async {
    try {
      final res = await _dio.getUri<String>(
        url,
        options: Options(headers: {
          'Cookie': session.cookieHeader,
          'User-Agent': session.userAgent,
          'Accept': 'application/json',
          'Referer': '${url.scheme}://${url.host}/',
          ...?headers,
        }),
      );
      return TransportResponse(
        status: res.statusCode ?? 0,
        body: res.data ?? '',
        contentType: res.headers.value('content-type'),
        setCookies: res.headers['set-cookie'] ?? const [],
        cfMitigated: res.headers.value('cf-mitigated') != null,
      );
    } on DioException catch (e) {
      throw FetchException(FetchError.network, e.type.name);
    }
  }
}
