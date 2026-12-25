package vn.edu.vhu.ltdd.chuotcon.admin;

import android.view.View;

import androidx.annotation.NonNull;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

/**
 * Helper xử lý WindowInsets an toàn cho Edge-to-Edge (Android 15+ / targetSdk 37),
 * giữ nguyên padding gốc trong XML và cộng thêm phần bar hệ thống.
 */
public final class EdgeToEdgeUtil {

    private EdgeToEdgeUtil() {
    }

    public static void apDungTopInset(@NonNull View view) {
        apDungInset(view, true, false);
    }

    public static void apDungBottomInset(@NonNull View view) {
        apDungInset(view, false, true);
    }

    public static void apDungTopVaBottomInset(@NonNull View view) {
        apDungInset(view, true, true);
    }

    private static void apDungInset(@NonNull View view, boolean themTop, boolean themBottom) {
        final int padLeft = view.getPaddingLeft();
        final int padTop = view.getPaddingTop();
        final int padRight = view.getPaddingRight();
        final int padBottom = view.getPaddingBottom();

        ViewCompat.setOnApplyWindowInsetsListener(view, (v, insets) -> {
            Insets bars = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            v.setPadding(
                    padLeft,
                    padTop + (themTop ? bars.top : 0),
                    padRight,
                    padBottom + (themBottom ? bars.bottom : 0)
            );
            return insets;
        });
        ViewCompat.requestApplyInsets(view);
    }
}
