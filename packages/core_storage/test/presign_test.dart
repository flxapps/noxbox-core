import 'package:core_storage/core_storage.dart';
import 'package:test/test.dart';

// The presigned GET from AWS's "Authenticating Requests: Using Query
// Parameters (AWS Signature Version 4)" page for Amazon S3.
void main() {
  test('matches the AWS example for a presigned GET', () {
    final signed = S3Presigner.sign(
      S3Config(
        endpoint: Uri.parse('https://s3.amazonaws.com'),
        region: 'us-east-1',
        bucket: 'examplebucket',
        accessKey: 'AKIAIOSFODNN7EXAMPLE',
        secretKey: 'wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY',
      ),
      method: 'GET',
      key: 'test.txt',
      now: DateTime.utc(2013, 5, 24),
      expiresIn: const Duration(seconds: 86400),
    );
    expect(
      signed.url.toString(),
      'https://examplebucket.s3.amazonaws.com/test.txt'
      '?X-Amz-Algorithm=AWS4-HMAC-SHA256'
      '&X-Amz-Credential=AKIAIOSFODNN7EXAMPLE%2F20130524%2Fus-east-1%2Fs3%2Faws4_request'
      '&X-Amz-Date=20130524T000000Z'
      '&X-Amz-Expires=86400'
      '&X-Amz-SignedHeaders=host'
      '&X-Amz-Signature=aeeed9bbccd4d02ee5c0109b86d86835f995330da4c265957d157751f604d404',
    );
    expect(signed.expires, DateTime.utc(2013, 5, 25));
  });
}
