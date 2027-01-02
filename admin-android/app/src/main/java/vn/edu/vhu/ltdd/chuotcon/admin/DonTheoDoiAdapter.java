package vn.edu.vhu.ltdd.chuotcon.admin;

import android.content.Context;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.core.content.ContextCompat;
import androidx.recyclerview.widget.RecyclerView;

import com.google.android.material.card.MaterialCardView;

import java.util.List;



public class DonTheoDoiAdapter extends RecyclerView.Adapter<DonTheoDoiAdapter.ViewHolder> {

    public interface OnItemClickListener {
        void onItemClick(ApiService.DonHangApi donHang);
    }

    private final List<ApiService.DonHangApi> danhSach;
    private final OnItemClickListener listener;

    public DonTheoDoiAdapter(List<ApiService.DonHangApi> danhSach, OnItemClickListener listener) {
        this.danhSach = danhSach;
        this.listener = listener;
    }

    @NonNull
    @Override
    public ViewHolder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View view = LayoutInflater.from(parent.getContext()).inflate(R.layout.item_don_theo_doi, parent, false);
        return new ViewHolder(view);
    }

    @Override
    public void onBindViewHolder(@NonNull ViewHolder holder, int position) {
        ApiService.DonHangApi don = danhSach.get(position);

        holder.tvMaDon.setText(don.ma_van_don != null ? don.ma_van_don : "---");
        holder.tvNguoiNhan.setText(don.nguoi_nhan != null ? don.nguoi_nhan : "");
        holder.tvDiaChi.setText(don.dia_chi != null ? don.dia_chi : "");

        // Định dạng tiền COD và khối lượng
        int cod = 0;
        try {
            if (don.tien_cod != null) cod = (int) Double.parseDouble(don.tien_cod);
        } catch (Exception ignored) {}
        holder.tvTienCod.setText("COD: " + DonHang.dinhDangTien(cod));
        String ngayGioNgan = DieuPhoiUtil.dinhDangNgayGioNganVN(don.han_giao);
        String trongLuong = (don.trong_luong != null ? don.trong_luong : "0") + " kg";
        holder.tvTrongLuong.setText(!ngayGioNgan.isEmpty() ? ngayGioNgan + " · " + trongLuong : trongLuong);

        // Hiển thị tên Shipper phụ trách
        Context ctx = holder.itemView.getContext();
        if (don.ten_shipper != null && !don.ten_shipper.isEmpty()) {
            holder.tvShipper.setText("Shipper: " + don.ten_shipper);
            holder.tvShipper.setTextColor(ContextCompat.getColor(ctx, R.color.info_blue));
        } else {
            holder.tvShipper.setText("Chưa có Shipper phụ trách");
            holder.tvShipper.setTextColor(ContextCompat.getColor(ctx, R.color.text_muted));
        }

        // Badge 9 trạng thái đồng bộ toàn hệ thống
        TrangThaiUiUtil.apDungBadgeDonHang(ctx, holder.cardTrangThai, holder.tvTrangThai, don.trang_thai);

        // Bắt sự kiện chạm vào ô đơn hàng
        holder.itemView.setOnClickListener(v -> {
            int p = holder.getBindingAdapterPosition();
            if (p != RecyclerView.NO_POSITION && listener != null) {
                listener.onItemClick(danhSach.get(p));
            }
        });
    }

    @Override
    public int getItemCount() {
        return danhSach.size();
    }

    public static class ViewHolder extends RecyclerView.ViewHolder {
        TextView tvMaDon, tvNguoiNhan, tvDiaChi, tvShipper, tvTienCod, tvTrongLuong, tvTrangThai;
        MaterialCardView cardTrangThai;

        public ViewHolder(@NonNull View itemView) {
            super(itemView);
            tvMaDon = itemView.findViewById(R.id.tvMaDon);
            tvNguoiNhan = itemView.findViewById(R.id.tvNguoiNhan);
            tvDiaChi = itemView.findViewById(R.id.tvDiaChi);
            tvShipper = itemView.findViewById(R.id.tvShipper);
            tvTienCod = itemView.findViewById(R.id.tvTienCod);
            tvTrongLuong = itemView.findViewById(R.id.tvTrongLuong);
            tvTrangThai = itemView.findViewById(R.id.tvTrangThai);
            cardTrangThai = itemView.findViewById(R.id.cardTrangThai);
        }
    }
}