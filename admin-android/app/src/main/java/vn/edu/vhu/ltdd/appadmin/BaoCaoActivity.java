package vn.edu.vhu.ltdd.appadmin;

import android.os.Bundle;

import androidx.appcompat.app.AppCompatActivity;

public class BaoCaoActivity extends AppCompatActivity {

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_bao_cao);

        // Nút quay lại Bàn điều phối
        findViewById(R.id.btnQuayLai).setOnClickListener(v -> finish());
    }
}