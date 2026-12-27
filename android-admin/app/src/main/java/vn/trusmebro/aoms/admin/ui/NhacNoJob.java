package vn.trusmebro.aoms.admin.ui;

import android.Manifest;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.job.JobInfo;
import android.app.job.JobParameters;
import android.app.job.JobScheduler;
import android.app.job.JobService;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Build;

import androidx.core.app.NotificationCompat;
import androidx.core.app.NotificationManagerCompat;
import androidx.core.app.TaskStackBuilder;
import androidx.core.content.ContextCompat;

import java.math.BigDecimal;
import java.util.Calendar;
import java.util.List;

import vn.trusmebro.aoms.admin.R;
import vn.trusmebro.aoms.admin.billing.CongNo;
import vn.trusmebro.aoms.admin.data.ApiException;
import vn.trusmebro.aoms.admin.data.Async;
import vn.trusmebro.aoms.admin.data.BillingRepository;
import vn.trusmebro.aoms.admin.data.Session;

/**
 * Once a day, from 8 a.m., tells the manager on this phone which apartments are overdue; tapping opens "Công nợ".
 * One-shot job that books the next day's when done: a periodic job cannot be tied to a time of day.
 */
public class NhacNoJob extends JobService {
    private static final int GIO = 8;
    private static final int SO_DONG = 5;
    private static final String KENH = "nhac_no";
    private static final int ID_THONG_BAO = 1;
    /** Two ids in turn, because scheduling the id that is running would stop it. */
    private static final int JOB_A = 1;
    private static final int JOB_B = 2;

    /** Books the daily check if this phone is signed in as a manager and none is booked yet. */
    static void henGio(Context context) {
        JobScheduler scheduler = context.getSystemService(JobScheduler.class);
        if (laQuanLy(context) && scheduler.getAllPendingJobs().isEmpty()) {
            hen(context, JOB_A);
        }
    }

    /** On sign-out: no more checks, and the debt list leaves the notification shade. */
    static void huy(Context context) {
        context.getSystemService(JobScheduler.class).cancelAll();
        NotificationManagerCompat.from(context).cancel(ID_THONG_BAO);
    }

    private static void hen(Context context, int jobId) {
        context.getSystemService(JobScheduler.class).schedule(
                new JobInfo.Builder(jobId, new ComponentName(context, NhacNoJob.class))
                        .setMinimumLatency(choDen(GIO, Calendar.getInstance()))
                        .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
                        .setPersisted(true)
                        .build());
    }

    /** Milliseconds from {@code luc} to the next {@code gio}:00, always in the future. */
    static long choDen(int gio, Calendar luc) {
        Calendar den = (Calendar) luc.clone();
        den.set(Calendar.HOUR_OF_DAY, gio);
        den.set(Calendar.MINUTE, 0);
        den.set(Calendar.SECOND, 0);
        den.set(Calendar.MILLISECOND, 0);
        if (!den.after(luc)) {
            den.add(Calendar.DAY_OF_MONTH, 1);
        }
        return den.getTimeInMillis() - luc.getTimeInMillis();
    }

    private static boolean laQuanLy(Context context) {
        Session session = new Session(context);
        return session.token() != null && Session.QUAN_LY.equals(session.vaiTro());
    }

    @Override
    public boolean onStartJob(JobParameters params) {
        if (!laQuanLy(this)) {
            return false;
        }
        Async.run(() -> CongNo.quaHan(CongNo.theoCanHo(new BillingRepository(this).congNo())),
                new Async.Callback<List<CongNo.CanHoNo>>() {
                    @Override
                    public void onSuccess(List<CongNo.CanHoNo> rows) {
                        // The manager may have signed out while the request was running.
                        if (laQuanLy(NhacNoJob.this)) {
                            thongBao(rows);
                            hen(NhacNoJob.this, params.getJobId() == JOB_A ? JOB_B : JOB_A);
                        }
                        jobFinished(params, false);
                    }

                    @Override
                    public void onError(Exception error) {
                        // 401 already cleared the session; signing in again books a new check.
                        jobFinished(params, !(error instanceof ApiException) || ((ApiException) error).status != 401);
                    }
                });
        return true;
    }

    @Override
    public boolean onStopJob(JobParameters params) {
        return true;
    }

    private void thongBao(List<CongNo.CanHoNo> rows) {
        NotificationManagerCompat manager = NotificationManagerCompat.from(this);
        if (rows.isEmpty()) {
            manager.cancel(ID_THONG_BAO);
            return;
        }
        if (Build.VERSION.SDK_INT >= 33 && ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
                != PackageManager.PERMISSION_GRANTED) {
            return;
        }
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(new NotificationChannel(KENH, getString(R.string.kenh_nhac_no),
                    NotificationManager.IMPORTANCE_DEFAULT));
        }
        BigDecimal tong = BigDecimal.ZERO;
        StringBuilder dong = new StringBuilder();
        for (int i = 0; i < rows.size(); i++) {
            CongNo.CanHoNo row = rows.get(i);
            tong = tong.add(row.tong);
            if (i < SO_DONG) {
                dong.append(getString(R.string.nhac_no_dong, row.maCanHo, row.thang.size(), Ui.tien(row.tong))).append('\n');
            }
        }
        if (rows.size() > SO_DONG) {
            dong.append(getString(R.string.nhac_no_con_nua, rows.size() - SO_DONG));
        }
        String tongNo = getString(R.string.nhac_no_tong, Ui.tien(tong));
        PendingIntent mo = TaskStackBuilder.create(this)
                .addNextIntent(new Intent(this, MainActivity.class))
                .addNextIntent(HostActivity.intent(this, HostActivity.CONG_NO))
                .getPendingIntent(0, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        manager.notify(ID_THONG_BAO, new NotificationCompat.Builder(this, KENH)
                .setSmallIcon(R.drawable.ic_notification)
                .setColor(ContextCompat.getColor(this, R.color.brand))
                .setContentTitle(getString(R.string.nhac_no_so_can, rows.size()))
                .setContentText(tongNo)
                .setStyle(new NotificationCompat.BigTextStyle().bigText(tongNo + "\n" + dong.toString().trim()))
                // Names no resident, but debts stay off a locked screen.
                .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
                .setContentIntent(mo)
                .setAutoCancel(true)
                .build());
    }
}
