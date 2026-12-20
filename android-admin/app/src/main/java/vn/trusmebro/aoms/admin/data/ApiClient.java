package vn.trusmebro.aoms.admin.data;

import android.content.Context;
import android.util.Log;

import org.json.JSONObject;

import java.io.IOException;
import java.util.concurrent.TimeUnit;

import okhttp3.OkHttpClient;
import okhttp3.Request;
import okhttp3.ResponseBody;
import okhttp3.logging.HttpLoggingInterceptor;
import retrofit2.Call;
import retrofit2.Response;
import retrofit2.Retrofit;
import retrofit2.converter.gson.GsonConverterFactory;
import vn.trusmebro.aoms.admin.BuildConfig;

/** Retrofit 2 + Gson client (course Phụ lục 2): adds the JWT, long timeouts for Render cold starts. */
public final class ApiClient {
    /** Log tag carries the group code (course anti-copy rule). */
    public static final String TAG = "TRUSMEBRO_AOMS";

    private static ApiService service;
    /** Base URL the cached service was built for; a different server choice rebuilds it. */
    private static String serviceUrl;

    private ApiClient() {
    }

    public static synchronized ApiService get(Context context) {
        String url = MayChu.hienTai(context);
        if (service == null || !url.equals(serviceUrl)) {
            Session session = new Session(context);
            HttpLoggingInterceptor logging = new HttpLoggingInterceptor(message -> Log.d(TAG, message));
            logging.setLevel(BuildConfig.DEBUG ? HttpLoggingInterceptor.Level.BASIC : HttpLoggingInterceptor.Level.NONE);
            logging.redactHeader("Authorization");

            OkHttpClient client = new OkHttpClient.Builder()
                    .addInterceptor(chain -> {
                        Request.Builder request = chain.request().newBuilder();
                        String token = session.token();
                        if (token != null) {
                            request.header("Authorization", "Bearer " + token);
                        }
                        return chain.proceed(request.build());
                    })
                    .addInterceptor(logging)
                    // Render free tier sleeps; the first request can take about a minute.
                    .connectTimeout(90, TimeUnit.SECONDS)
                    .readTimeout(90, TimeUnit.SECONDS)
                    .build();

            serviceUrl = url;
            service = new Retrofit.Builder()
                    .baseUrl(url + "/")
                    .client(client)
                    .addConverterFactory(GsonConverterFactory.create())
                    .build()
                    .create(ApiService.class);
        }
        return service;
    }

    /**
     * Runs the call on the current (background) thread. Non-2xx becomes ApiException carrying the
     * backend's "loi" message; 401 also clears the stored session so the UI can send the user to login.
     */
    public static <T> T goi(Context context, Call<T> call) throws IOException, ApiException {
        Response<T> response = call.execute();
        if (response.isSuccessful()) {
            return response.body();
        }
        if (response.code() == 401) {
            new Session(context).clear();
        }
        String loi = "Lỗi máy chủ (" + response.code() + ")";
        try (ResponseBody error = response.errorBody()) {
            if (error != null) {
                loi = new JSONObject(error.string()).optString("loi", loi);
            }
        } catch (Exception ignored) {
            // Non-JSON error page (e.g. proxy): keep the status-code message.
        }
        Log.w(TAG, call.request().method() + " " + call.request().url().encodedPath() + " -> " + response.code());
        throw new ApiException(response.code(), loi);
    }
}
