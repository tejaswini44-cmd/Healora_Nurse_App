import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:healora/services/api_service.dart';
import 'dart:io'
    show HttpClient, HttpClientRequest, HttpClientResponse, HttpStatus;
import 'dart:developer' as developer;

// Custom NetworkImage that adds authentication token to requests
class NetworkImageWithAuth extends ImageProvider<NetworkImageWithAuth> {
  final String url;
  final double scale;
  final Map<String, String>? headers;
  final int maxRetries;
  final Duration retryDelay;
  final bool useCache;

  NetworkImageWithAuth(
    this.url, {
    this.scale = 1.0,
    this.headers,
    this.maxRetries = 3,
    this.retryDelay = const Duration(seconds: 2),
    this.useCache = true,
  });

  @override
  Future<NetworkImageWithAuth> obtainKey(ImageConfiguration configuration) {
    return SynchronousFuture<NetworkImageWithAuth>(this);
  }

  @override
  ImageStreamCompleter loadBuffer(
      NetworkImageWithAuth key, DecoderBufferCallback decode) {
    final StreamController<ImageChunkEvent> chunkEvents =
        StreamController<ImageChunkEvent>();

    return MultiFrameImageStreamCompleter(
      codec: _loadAsync(key, chunkEvents, decode),
      chunkEvents: chunkEvents.stream,
      scale: key.scale,
      debugLabel: key.url,
      informationCollector: () sync* {
        yield DiagnosticsProperty<ImageProvider>('Image provider', this);
        yield DiagnosticsProperty<NetworkImageWithAuth>('Image key', key);
      },
    );
  }

  Future<ui.Codec> _loadAsync(
    NetworkImageWithAuth key,
    StreamController<ImageChunkEvent> chunkEvents,
    DecoderBufferCallback decode,
  ) async {
    try {
      developer.log('Loading image: ${key.url}', name: 'NetworkImageWithAuth');

      // Get token for authentication
      final token = await ApiService.getToken();

      int retryCount = 0;
      Exception? lastException;

      while (retryCount <= maxRetries) {
        try {
          // Use the URL as is - timestamp should already be added by the caller
          final Uri resolved = Uri.parse(key.url);
          final HttpClient client = HttpClient()
            ..connectionTimeout = const Duration(seconds: 15)
            ..idleTimeout = const Duration(seconds: 30);

          if (!useCache) {
            // Disable caching if specified
            client.autoUncompress = true;
          }

          final HttpClientRequest request = await client.getUrl(resolved);

          // Add Authorization header with token
          if (token != null) {
            request.headers.add('Authorization', 'Bearer $token');
            developer.log('Added auth token to request for: ${key.url}',
                name: 'NetworkImageWithAuth');
          } else {
            developer.log('No auth token available for: ${key.url}',
                name: 'NetworkImageWithAuth');
          }

          // Add headers if provided
          if (headers != null) {
            headers!.forEach((String name, String value) {
              request.headers.add(name, value);
            });
          }

          // Add detailed debugging headers
          request.headers.add('Accept', 'image/*');

          // Add cache control if not using cache
          if (!useCache) {
            request.headers
                .add('Cache-Control', 'no-cache, no-store, must-revalidate');
            request.headers.add('Pragma', 'no-cache');
            request.headers.add('Expires', '0');
          }

          developer.log('Sending image request to: ${key.url} with auth header',
              name: 'NetworkImageWithAuth');
          final HttpClientResponse response = await request.close();
          developer.log(
              'Response status: ${response.statusCode} for: ${key.url}',
              name: 'NetworkImageWithAuth');

          if (response.statusCode != HttpStatus.ok) {
            throw Exception(
                'HTTP request failed, statusCode: ${response.statusCode}, ${key.url}');
          }

          final Uint8List bytes = await consolidateHttpClientResponseBytes(
            response,
            onBytesReceived: (int cumulative, int? total) {
              chunkEvents.add(ImageChunkEvent(
                cumulativeBytesLoaded: cumulative,
                expectedTotalBytes: total,
              ));
            },
          );

          if (bytes.lengthInBytes == 0) {
            throw Exception(
                'NetworkImageWithAuth is an empty file: ${key.url}');
          }

          developer.log(
              'Image loaded successfully: ${bytes.lengthInBytes} bytes for: ${key.url}',
              name: 'NetworkImageWithAuth');

          // Convert bytes to ImmutableBuffer
          final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
          return decode(buffer);
        } catch (e) {
          lastException = e is Exception ? e : Exception('$e');
          developer.log(
              'Error loading image (attempt ${retryCount + 1}): $e for URL: ${key.url}',
              name: 'NetworkImageWithAuth',
              error: e);

          if (retryCount < maxRetries) {
            // Wait before retrying
            await Future.delayed(retryDelay * (retryCount + 1));
            retryCount++;
          } else {
            rethrow;
          }
        }
      }

      throw lastException ??
          Exception('Failed to load image after $maxRetries retries');
    } catch (e) {
      developer.log('Error in NetworkImageWithAuth: $e',
          name: 'NetworkImageWithAuth', error: e);
      rethrow;
    } finally {
      chunkEvents.close();
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other.runtimeType != runtimeType) return false;
    return other is NetworkImageWithAuth &&
        other.url == url &&
        other.scale == scale;
  }

  @override
  int get hashCode => Object.hash(url, scale);

  @override
  String toString() => 'NetworkImageWithAuth("$url", scale: $scale)';
}
