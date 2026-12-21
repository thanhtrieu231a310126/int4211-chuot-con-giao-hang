import 'package:flutter/material.dart';

class AnhBangChung extends StatelessWidget {
  final String url;
  const AnhBangChung({super.key, required this.url});
  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return const Text('Đường dẫn ảnh chưa hợp lệ. Bạn hãy tải lại lịch sử.');
    }
    return Image.network(
      url,
      height: 220,
      width: double.infinity,
      fit: BoxFit.contain,
      semanticLabel: 'Ảnh bằng chứng giao hàng',
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const SizedBox(
          height: 220,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 8),
                Text('Đang tải ảnh bằng chứng…'),
              ],
            ),
          ),
        );
      },
      errorBuilder: (_, error, stack) => const SizedBox(
        height: 100,
        child: Center(
          child: Text(
            'Chưa tải được ảnh. Bạn hãy kiểm tra kết nối rồi tải lại lịch sử.',
          ),
        ),
      ),
    );
  }
}
