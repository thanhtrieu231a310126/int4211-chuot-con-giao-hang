package vn.edu.vhu.ltdd.chuotcon.admin;

import android.graphics.Color;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.card.MaterialCardView;

import java.util.List;



public class ShipperAdapter extends RecyclerView.Adapter<ShipperAdapter.ViewHolder> {

    public interface OnShipperClickListener {
        void onShipperClick(ApiService.ShipperApi shipper);
    }

    private final List<ApiService.ShipperApi> danhSach;
    private final OnShipperClickListener listener;

    public ShipperAdapter(List<ApiService.ShipperApi> danhSach, OnShipperClickListener listener) {
        this.danhSach = danhSach;
        this.listener = listener;
    }

    @NonNull
    @Override
    public ViewHolder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View view = LayoutInflater.from(parent.getContext())
                .inflate(R.layout.item_shipper, parent, false);
        return new ViewHolder(view);
    }

    @Override
    public void onBindViewHolder(@NonNull ViewHolder holder, int position) {
        ApiService.ShipperApi s = danhSach.get(position);

        String hoTen = (s.ho_ten != null && !s.ho_ten.isEmpty()) ? s.ho_ten : "Shipper #" + s.id;
        String sdt = (s.sdt != null && !s.sdt.isEmpty()) ? s.sdt : "Chưa có SĐT";
        String bienSo = (s.bien_so != null && !s.bien_so.isEmpty()) ? s.bien_so : "Chưa có biển số";

        holder.tvTenShipper.setText(hoTen);
        holder.tvSdtBienSo.setText("SĐT: " + sdt + "  •  Biển số: " + bienSo);

        // Hiển thị tải trọng đang cầm / tối đa
        if (s.so_don_toi_da > 0 && s.so_don_dang_cam >= s.so_don_toi_da) {
            holder.tvTaiTrong.setText("Đang cầm: " + s.so_don_dang_cam + " / " + s.so_don_toi_da + " đơn (Đầy tải)");
            holder.tvTaiTrong.setTextColor(Color.parseColor("#C2410C"));
        } else {
            holder.tvTaiTrong.setText("Đang cầm: " + s.so_don_dang_cam + " / " + s.so_don_toi_da + " đơn");
            holder.tvTaiTrong.setTextColor(Color.parseColor("#2563EB"));
        }

        // Gắn màu Soft Badge cho 3 trạng thái RANH / BAN / NGHI
        String tt = s.trang_thai != null ? s.trang_thai : "";
        if ("NGHI".equals(tt)) {
            holder.tvTrangThaiShipper.setText("Nghỉ");
            holder.tvTrangThaiShipper.setTextColor(Color.parseColor("#B91C1C"));
            holder.cardTrangThaiShipper.setCardBackgroundColor(Color.parseColor("#FEE2E2"));
            holder.cardTrangThaiShipper.setStrokeColor(Color.parseColor("#FCA5A5"));
        } else if ("BAN".equals(tt)) {
            holder.tvTrangThaiShipper.setText("Bận");
            holder.tvTrangThaiShipper.setTextColor(Color.parseColor("#B45309"));
            holder.cardTrangThaiShipper.setCardBackgroundColor(Color.parseColor("#FEF3C7"));
            holder.cardTrangThaiShipper.setStrokeColor(Color.parseColor("#FCD34D"));
        } else {
            holder.tvTrangThaiShipper.setText("Rảnh");
            holder.tvTrangThaiShipper.setTextColor(Color.parseColor("#15803D"));
            holder.cardTrangThaiShipper.setCardBackgroundColor(Color.parseColor("#DCFCE7"));
            holder.cardTrangThaiShipper.setStrokeColor(Color.parseColor("#86EFAC"));
        }

        holder.itemView.setOnClickListener(v -> {
            int pos = holder.getBindingAdapterPosition();
            if (pos != RecyclerView.NO_POSITION && listener != null) {
                listener.onShipperClick(danhSach.get(pos));
            }
        });
    }

    @Override
    public int getItemCount() {
        return danhSach.size();
    }

    public static class ViewHolder extends RecyclerView.ViewHolder {
        TextView tvTenShipper, tvSdtBienSo, tvTaiTrong, tvTrangThaiShipper;
        MaterialCardView cardTrangThaiShipper;

        public ViewHolder(@NonNull View itemView) {
            super(itemView);
            tvTenShipper = itemView.findViewById(R.id.tvTenShipper);
            tvSdtBienSo = itemView.findViewById(R.id.tvSdtBienSo);
            tvTaiTrong = itemView.findViewById(R.id.tvTaiTrong);
            tvTrangThaiShipper = itemView.findViewById(R.id.tvTrangThaiShipper);
            cardTrangThaiShipper = itemView.findViewById(R.id.cardTrangThaiShipper);
        }
    }
}