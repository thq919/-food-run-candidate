import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:food_run/network/api_exception.dart';

class HttpClient {
  HttpClient._privateConstructor();

  static final HttpClient _instance = HttpClient._privateConstructor();

  factory HttpClient() {
    return _instance;
  }

  Future<dynamic> getRequest({required String url, String? token}) async {
    http.Response response;

    log(url);

    var headers = {
      'Content-Type': 'application/json',
    };

    if (token != null) {
      headers['Authorization'] = 'Token $token';
    }

    try {
      response = await http.get(Uri.parse(url), headers: headers);
      final statusCode = response.statusCode;
      if (statusCode >= 200 && statusCode < 299) {
        if (response.body.isEmpty) {
          return '';
        } else {
          final str = const Utf8Decoder().convert(response.bodyBytes);
          return jsonDecode(str);
        }
      } else if (statusCode >= 400 && statusCode < 500) {
        final error = const Utf8Decoder().convert(response.bodyBytes);
        log(error);
        throw ClientErrorException();
      } else if (statusCode >= 500 && statusCode < 600) {
        final error = const Utf8Decoder().convert(response.bodyBytes);
        log(error);
        throw ServerErrorException();
      } else {
        throw UnknownException();
      }
    } on SocketException {
      throw ConnectionException();
    }
  }

  Future<dynamic> postRequest(
    String url,
    Map<String, dynamic> body, {
    String? token,
    bool? throwClientErrorText,
    bool? throwServerErrorText,
  }) async {
    http.Response response;

    log(url);

    var headers = {'Content-Type': 'application/json'};

    if (token != null) {
      headers['Authorization'] = 'Token $token';
    }

    try {
      response = await http.post(
        Uri.parse(url),
        body: jsonEncode(body),
        headers: headers,
      );
      final statusCode = response.statusCode;
      if (statusCode >= 200 && statusCode < 299) {
        if (response.body.isEmpty) {
          return '';
        } else {
          final str = const Utf8Decoder().convert(response.bodyBytes);
          return jsonDecode(str);
        }
      } else if (statusCode >= 400 && statusCode < 500) {
        final error = const Utf8Decoder().convert(response.bodyBytes);
        final errorJson = jsonDecode(error);
        log(error);
        throw ClientErrorException(
            error: throwClientErrorText ?? false ? errorJson : null);
      } else if (statusCode >= 500 && statusCode < 600) {
        final error = const Utf8Decoder().convert(response.bodyBytes);
        final errorJson = jsonDecode(error);
        throw ServerErrorException(
            error: (throwServerErrorText ?? false) ? errorJson : null);
      } else {
        throw UnknownException();
      }
    } on SocketException {
      throw ConnectionException();
    }
  }

  Future<dynamic> patchRequest({
    required String url,
    String? token,
    Map<String, dynamic>? body,
  }) async {
    http.Response response;

    log(url);

    var headers = {
      'Content-Type': 'application/json',
    };

    if (token != null) {
      headers['Authorization'] = 'Token $token';
    }

    try {
      response = await http.patch(
        Uri.parse(url),
        headers: headers,
        body: jsonEncode(body),
      );
      final statusCode = response.statusCode;
      if (statusCode >= 200 && statusCode < 299) {
        if (response.body.isEmpty) {
          return '';
        } else {
          final str = const Utf8Decoder().convert(response.bodyBytes);
          return jsonDecode(str);
        }
      } else if (statusCode >= 400 && statusCode < 500) {
        final error = const Utf8Decoder().convert(response.bodyBytes);
        log(error);
        throw ClientErrorException();
      } else if (statusCode >= 500 && statusCode < 600) {
        final error = const Utf8Decoder().convert(response.bodyBytes);
        log(error);
        throw ServerErrorException();
      } else {
        throw UnknownException();
      }
    } on SocketException {
      throw ConnectionException();
    }
  }

  Future<dynamic> deleteRequest(
    String url,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    http.Response response;

    log(url);

    var headers = {'Content-Type': 'application/json'};

    if (token != null) {
      headers['Authorization'] = 'Token $token';
    }

    try {
      response = await http.delete(
        Uri.parse(url),
        body: jsonEncode(body),
        headers: headers,
      );
      final statusCode = response.statusCode;
      if (statusCode >= 200 && statusCode < 299) {
        if (response.body.isEmpty) {
          return '';
        } else {
          final str = const Utf8Decoder().convert(response.bodyBytes);
          return jsonDecode(str);
        }
      } else if (statusCode >= 400 && statusCode < 500) {
        final error = const Utf8Decoder().convert(response.bodyBytes);
        log(error);
        throw ClientErrorException();
      } else if (statusCode >= 500 && statusCode < 600) {
        throw ServerErrorException();
      } else {
        throw UnknownException();
      }
    } on SocketException {
      throw ConnectionException();
    }
  }
}




/*
Список ошибок в текущем HttpClient см исправление 

    Дублирование кода – обработка ответа (декодирование, проверка статуса, выброс исключений) повторяется в каждом методе. Это затрудняет поддержку и увеличивает риск расхождений.

    Небезопасное декодирование JSON при ошибках – в postRequest для тела ошибки вызывается jsonDecode(error) без проверки. Если сервер вернёт невалидный JSON (например, HTML или plain text), возникнет необработанное исключение, которое «убьёт» запрос вместо штатной ошибки.

    Избыточное декодирование UTF-8 – везде используется const Utf8Decoder().convert(response.bodyBytes), а затем jsonDecode. Проще и надёжнее использовать response.body – http пакет уже декодирует тело согласно charset из заголовка. Принудительное UTF-8 может испортить данные, если сервер использует другую кодировку.

    Неоднородная обработка ошибок:

        В postRequest есть параметры throwClientErrorText / throwServerErrorText, позволяющие передать тело ошибки в исключение. В остальных методах (getRequest, patchRequest, deleteRequest) такой возможности нет.

        В deleteRequest при статусе 5xx отсутствует лог ошибки (в отличие от других методов).

        В postRequest тело ошибки парсится в JSON даже тогда, когда флаг throwClientErrorText равен false – лишняя работа и риск исключения.

    Сомнительная сигнатура deleteRequest – параметр body обязательный, хотя для HTTP DELETE тело обычно не используется. Лучше сделать его опциональным или вовсе убрать.

    Отсутствие таймаутов – запросы могут висеть бесконечно, если сервер не отвечает. Нужно добавить timeout через .timeout().

    Потенциальная утечка чувствительных данных в логах – log(url) выводит полный URL, включая query-параметры и возможно токен авторизации (если он передан в URL, что не рекомендуется, но всё же). Стоит либо скрывать токен, либо использовать логирование только в debug-режиме.

    Отсутствие поддержки отмены запросов – нет возможности отменить запрос через CancelToken. При уходе с экрана запрос может продолжаться и вызвать коллбэк в уничтоженном виджете.

    Использование dynamic как возвращаемого типа – снижает типобезопасность. Желательно использовать дженерики или хотя бы Map<String, dynamic> / List<dynamic>.

    Нелогичные названия параметров – throwClientErrorText и throwServerErrorText не отражают сути (они управляют включением тела ошибки в исключение, а не самим выбрасыванием). Лучше переименовать в includeErrorBody.

    Избыточное логирование в каждом методе – вызов log(url) дублируется. Можно вынести в единый перехватчик.

    Ошибка в postRequest – в строке throw ClientErrorException(error: throwClientErrorText ?? false ? errorJson : null) сначала парсится errorJson, но если флаг false, объект errorJson всё равно создаётся. Это пустая трата ресурсов и риск.
  */