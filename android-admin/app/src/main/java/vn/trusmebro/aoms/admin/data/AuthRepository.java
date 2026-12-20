package vn.trusmebro.aoms.admin.data;

import android.content.Context;

/** POST /api/auth/dang-nhap; managers (QUAN_LY) and technicians (KY_THUAT) use the admin app. */
public final class AuthRepository {
    private final Context context;
    private final Session session;

    public AuthRepository(Context context) {
        this.context = context.getApplicationContext();
        this.session = new Session(this.context);
    }

    public void dangNhap(String email, String matKhau) throws Exception {
        ApiResponse.DangNhap result = ApiClient.goi(context,
                ApiClient.get(context).dangNhap(ApiResponse.body("email", email, "matKhau", matKhau)));
        // UX gate only: the backend still enforces roles on every admin endpoint.
        String vaiTro = result.nguoiDung.vaiTro;
        if (!Session.QUAN_LY.equals(vaiTro) && !Session.KY_THUAT.equals(vaiTro)) {
            throw new ApiException(403, "Tài khoản cư dân hãy dùng app cư dân");
        }
        session.save(result.token, result.nguoiDung.hoTen, vaiTro);
    }
}
