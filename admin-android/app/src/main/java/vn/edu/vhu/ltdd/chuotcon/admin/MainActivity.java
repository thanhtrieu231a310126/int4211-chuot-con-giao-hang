package vn.edu.vhu.ltdd.chuotcon.admin;

import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Bundle;
import android.view.View;

import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;
import androidx.fragment.app.Fragment;

import com.google.android.material.bottomnavigation.BottomNavigationView;



public class MainActivity extends AppCompatActivity {

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        // Kiểm tra phiên đăng nhập và vai trò trước khi dựng giao diện
        SharedPreferences pref = getSharedPreferences("ChuotConPref", MODE_PRIVATE);
        String token = pref.getString("TOKEN", null);
        String vaiTro = pref.getString("VAI_TRO", null);
        if (token == null || token.isEmpty() || vaiTro == null || vaiTro.isEmpty()) {
            pref.edit().clear().apply();
            Intent intent = new Intent(this, LoginActivity.class);
            intent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TASK);
            startActivity(intent);
            finish();
            return;
        }

        boolean laQuanLy = "QUAN_LY".equals(vaiTro);
        setContentView(R.layout.activity_main);

        // Giữ lề ngang an toàn khi xoay ngang / tai thỏ mà không nhân đôi top/bottom inset của Fragment và BottomNav
        View rootMain = findViewById(R.id.rootMain);
        ViewCompat.setOnApplyWindowInsetsListener(rootMain, (v, insets) -> {
            Insets bars = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            v.setPadding(bars.left, 0, bars.right, 0);
            return insets;
        });
        ViewCompat.requestApplyInsets(rootMain);

        BottomNavigationView bottomNav = findViewById(R.id.bottomNav);
        // DIEU_PHOI không có quyền Đối soát COD & Báo cáo
        if (!laQuanLy) {
            bottomNav.getMenu().findItem(R.id.tabBaoCao).setVisible(false);
        }

        bottomNav.setOnItemSelectedListener(item -> {
            Fragment f;
            int id = item.getItemId();
            if (id == R.id.tabGiamSat) f = new GiamSatFragment();
            else if (id == R.id.tabShipper) f = new ShipperFragment();
            else if (id == R.id.tabBaoCao && laQuanLy) f = new BaoCaoFragment();
            else f = new DieuPhoiFragment();

            getSupportFragmentManager().beginTransaction()
                    .replace(R.id.khungNoiDung, f)
                    .commit(); // KHÔNG addToBackStack: bấm Back ở tab sẽ thoát app
            return true;
        });

        // Chỉ đặt tab mặc định khi khởi tạo lần đầu
        if (savedInstanceState == null) {
            bottomNav.setSelectedItemId(R.id.tabDieuPhoi);
        }
    }
}
