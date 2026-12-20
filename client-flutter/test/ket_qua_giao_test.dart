import 'dart:convert';

import 'package:app_client/models/don_hang.dart';
import 'package:app_client/screens/dang_nhap_screen.dart';
import 'package:app_client/screens/ket_qua_giao_screen.dart';
import 'package:app_client/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';

final anhPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aWQAAAABJRU5ErkJggg==',
);
const anhUrl = 'https://storage.test/anh-bang-chung/test.png';
const donTest = DonHang(
  id: 15,
  maDon: 'TEST015',
  tenNguoiNhan: 'Kiểm thử',
  diaChi: 'Địa chỉ kiểm thử',
  trangThai: 'DANG_GIAO',
  tienCod: 100000,
);

http.Response jsonTra(Object data, [int code = 200]) => http.Response(
  jsonEncode(data),
  code,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Widget appTest({bool thanhCong = true, Future<XFile?> Function()? chupAnh}) =>
    MaterialApp(
      home: KetQuaGiaoScreen(
        don: donTest,
        thanhCong: thanhCong,
        chupAnh:
            chupAnh ?? () async => XFile.fromData(anhPng, name: 'test.png'),
      ),
      routes: {'/dang-nhap': (_) => const DangNhapScreen()},
    );

Future<void> bam(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> gui(WidgetTester tester, {bool thanhCong = true}) async {
  await bam(
    tester,
    thanhCong ? 'Xác nhận giao thành công' : 'Xác nhận giao thất bại',
  );
  await bam(tester, 'Xác nhận');
}

void main() {
  setUp(() => ApiService.token = 'token-test');
  tearDown(ApiService.dangXuat);

  test('Upload multipart dung truong anh, MIME va Bearer', () async {
    await http.runWithClient(
      () async {
        expect(await ApiService.taiAnhBangChung(anhPng), anhUrl);
      },
      () => MockClient((req) async {
        expect(req.method, 'POST');
        expect(req.url.path, '/upload/anh');
        expect(req.headers['Authorization'], 'Bearer token-test');
        expect(
          req.headers['content-type'],
          contains('multipart/form-data; boundary='),
        );
        final multipart = latin1.decode(req.bodyBytes);
        expect(multipart, contains('name="anh"'));
        expect(multipart.toLowerCase(), contains('content-type: image/png'));
        return jsonTra({'anhUrl': anhUrl});
      }),
    );
  });

  test('Anh rong, qua 5MB va sai dinh dang khong duoc gui', () async {
    await http.runWithClient(
      () async {
        for (final bytes in [
          Uint8List(0),
          Uint8List(ApiService.gioiHanAnh + 1),
          Uint8List.fromList([1, 2, 3]),
        ]) {
          await expectLater(ApiService.taiAnhBangChung(bytes), throwsException);
        }
        expect(
          ApiService.dinhDangAnh(Uint8List.fromList([255, 216, 255])),
          'jpeg',
        );
      },
      () => MockClient((_) async {
        fail('Khong duoc goi server voi anh loi');
      }),
    );
  });

  test('That bai thieu ly do hoac anh khong duoc PATCH', () async {
    await http.runWithClient(
      () async {
        await expectLater(
          ApiService.ketThucGiaoHang(15, thanhCong: false, anhUrl: anhUrl),
          throwsException,
        );
        await expectLater(
          ApiService.ketThucGiaoHang(15, thanhCong: true, anhUrl: ''),
          throwsException,
        );
      },
      () => MockClient((_) async {
        fail('Khong duoc PATCH khi thieu du lieu');
      }),
    );
  });

  testWidgets('Huy camera va thieu anh khong gui len server', (tester) async {
    await http.runWithClient(
      () async {
        await tester.pumpWidget(appTest(chupAnh: () async => null));
        await bam(tester, 'Chụp ảnh bằng chứng');
        await bam(tester, 'Xác nhận giao thành công');
        expect(
          find.textContaining('chụp ảnh bằng chứng trước'),
          findsOneWidget,
        );
      },
      () => MockClient((_) async {
        fail('Chua co anh khong goi server');
      }),
    );
  });

  testWidgets('Camera bi tu choi co huong dan thu lai', (tester) async {
    await tester.pumpWidget(
      appTest(
        chupAnh: () async =>
            throw PlatformException(code: 'camera_access_denied'),
      ),
    );
    await bam(tester, 'Chụp ảnh bằng chứng');
    expect(find.textContaining('kiểm tra quyền camera'), findsOneWidget);
  });

  testWidgets('Upload 503 giu anh va khong gui PATCH', (tester) async {
    var upload = 0;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(appTest());
        await bam(tester, 'Chụp ảnh bằng chứng');
        await gui(tester);
        expect(upload, 1);
        expect(find.text('Chụp lại ảnh'), findsOneWidget);
        expect(find.text('Máy chủ chưa cấu hình lưu trữ ảnh'), findsOneWidget);
      },
      () => MockClient((req) async {
        expect(req.url.path, '/upload/anh');
        upload++;
        return jsonTra({'loi': 'Máy chủ chưa cấu hình lưu trữ ảnh'}, 503);
      }),
    );
  });

  testWidgets('PATCH loi giu anh, thu lai dung URL cu va tra don thanh cong', (
    tester,
  ) async {
    var uploads = 0;
    var patches = 0;
    DonHang? ketQua;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () async {
                    ketQua = await Navigator.of(context).push<DonHang>(
                      MaterialPageRoute(
                        builder: (_) => KetQuaGiaoScreen(
                          don: donTest,
                          thanhCong: true,
                          chupAnh: () async =>
                              XFile.fromData(anhPng, name: 'test.png'),
                        ),
                      ),
                    );
                  },
                  child: const Text('Mở'),
                ),
              ),
            ),
          ),
        );
        await bam(tester, 'Mở');
        await bam(tester, 'Chụp ảnh bằng chứng');
        await gui(tester);
        expect(ketQua, isNull);
        expect(find.text('Lỗi thử nghiệm'), findsOneWidget);
        await bam(tester, 'Kiểm tra kết quả trên máy chủ');
        expect(patches, 1);
        await gui(tester);
        expect(uploads, 1);
        expect(patches, 2);
        expect(ketQua?.trangThai, 'THANH_CONG');
      },
      () => MockClient((req) async {
        if (req.method == 'GET') {
          return jsonTra({'id': 15, 'tien_cod': 0, 'trang_thai': 'DANG_GIAO'});
        }
        if (req.url.path == '/upload/anh') {
          uploads++;
          return jsonTra({'anhUrl': anhUrl});
        }
        patches++;
        expect(jsonDecode(req.body), {
          'trangThai': 'THANH_CONG',
          'anhUrl': anhUrl,
        });
        return patches == 1
            ? jsonTra({'loi': 'Lỗi thử nghiệm'}, 500)
            : jsonTra({
                'id': 15,
                'ma_van_don': 'TEST015',
                'trang_thai': 'THANH_CONG',
                'tien_cod': 0,
              });
      }),
    );
  });

  testWidgets(
    'That bai lay danh muc that, bat buoc chon ly do va gui ghi chu',
    (tester) async {
      var patches = 0;
      await http.runWithClient(
        () async {
          await tester.pumpWidget(appTest(thanhCong: false));
          await tester.pumpAndSettle();
          await bam(tester, 'Chụp ảnh bằng chứng');
          await bam(tester, 'Xác nhận giao thất bại');
          expect(
            find.text('Bạn hãy chọn lý do giao thất bại.'),
            findsOneWidget,
          );
          expect(patches, 0);
          await tester.ensureVisible(find.byType(DropdownButtonFormField<int>));
          await tester.pumpAndSettle();
          await tester.tap(find.byType(DropdownButtonFormField<int>));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Không liên lạc được').last);
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), 'Gọi 3 lần');
          await gui(tester, thanhCong: false);
          expect(patches, 1);
        },
        () => MockClient((req) async {
          if (req.method == 'GET') {
            return jsonTra([
              {'id': 7, 'mo_ta': 'Không liên lạc được'},
            ]);
          }
          if (req.method == 'POST') return jsonTra({'anhUrl': anhUrl});
          patches++;
          expect(jsonDecode(req.body), {
            'trangThai': 'THAT_BAI',
            'anhUrl': anhUrl,
            'lyDoId': 7,
            'ghiChu': 'Gọi 3 lần',
          });
          return jsonTra({'loi': 'Lỗi thử nghiệm'}, 500);
        }),
      );
    },
  );

  testWidgets('Upload 401 xoa token va dua ve dang nhap', (tester) async {
    await http.runWithClient(() async {
      await tester.pumpWidget(appTest());
      await bam(tester, 'Chụp ảnh bằng chứng');
      await gui(tester);
      expect(ApiService.token, isNull);
      expect(find.byType(DangNhapScreen), findsOneWidget);
    }, () => MockClient((_) async => jsonTra({}, 401)));
  });
}
