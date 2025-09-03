package com.sotaid.nfc_reader;

import android.os.Bundle;

// import com.sotaid.nfc_reader.databinding.ActivityMrzreaderBinding;
import android.app.Activity;
import android.content.Intent;
import android.content.pm.ActivityInfo;
import android.os.Bundle;
import android.util.Log;

import androidx.activity.EdgeToEdge;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

import com.sotaid.android.R;
import com.sotaid.nfc_reader.mlkit.camera.CameraSource;
import com.sotaid.nfc_reader.mlkit.camera.CameraSourcePreview;
import com.sotaid.nfc_reader.mlkit.other.GraphicOverlay;
import com.sotaid.nfc_reader.mlkit.text.TextRecognitionProcessor;

import org.jmrtd.lds.icao.MRZInfo;

import java.io.IOException;

public class MRZReaderActivity extends AppCompatActivity  implements TextRecognitionProcessor.ResultListener {

    private CameraSource cameraSource = null;
    private CameraSourcePreview preview;
    private GraphicOverlay graphicOverlay;

    public static final String MRZ_RESULT = "MRZ_RESULT";
    private static final String DOCUMENT_TYPE = "document_type";

    private String documentType = "other";

    private static String TAG = MRZReaderActivity.class.getSimpleName();
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        EdgeToEdge.enable(this);
        setContentView(R.layout.activity_mrzreader);
        ViewCompat.setOnApplyWindowInsetsListener(findViewById(R.id.mrzreader), (v, insets) -> {
            Insets systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            v.setPadding(systemBars.left, systemBars.top, systemBars.right, systemBars.bottom);
            return insets;
        });

        if (getIntent().hasExtra(DOCUMENT_TYPE)) {
            documentType = getIntent().getStringExtra(DOCUMENT_TYPE);
            if (documentType.equals("passport")) {
                setRequestedOrientation(ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE);
            }
        }

        preview = findViewById(R.id.camera_source_preview);
        if (preview == null) {
            Log.d(TAG, "Preview is null");
        }
        graphicOverlay = findViewById(R.id.graphics_overlay);
        if (graphicOverlay == null) {
            Log.d(TAG, "graphicOverlay is null");
        }

        createCameraSource();
        startCameraSource();
    }

    @Override
    public void onResume() {
        super.onResume();
        startCameraSource();
    }

    /**
     * Stops the camera.
     */
    @Override
    protected void onPause() {
        super.onPause();
        preview.stop();
    }

    @Override
    public void onDestroy() {
        super.onDestroy();
        if (cameraSource != null) {
            //cameraSource.release();
        }
    }

    private void createCameraSource() {
        if (cameraSource == null) {
            cameraSource = new CameraSource(this, graphicOverlay);
            cameraSource.setFacing(CameraSource.CAMERA_FACING_BACK);
        }else {

        }
        cameraSource.setMachineLearningFrameProcessor(new TextRecognitionProcessor(documentType, this));
    }

    private void startCameraSource() {
        if (cameraSource != null) {
            try {
                if (preview == null) {
                    Log.d(TAG, "resume: Preview is null");
                }
                if (graphicOverlay == null) {
                    Log.d(TAG, "resume: graphOverlay is null");
                }
                preview.start(cameraSource, graphicOverlay);
            } catch (IOException e) {
                Log.e(TAG, "Unable to start camera source.", e);
                cameraSource.release();
                cameraSource = null;
            }
        }
    }

    @Override
    public void onSuccess(MRZInfo mrzInfo) {
        Intent intent = new Intent();
        intent.putExtra(DOCUMENT_TYPE, documentType);
        intent.putExtra(MRZ_RESULT, mrzInfo);
        setResult(RESULT_OK, intent);
        finish();
    }

    @Override
    public void onError(Exception exp) {
        setResult(Activity.RESULT_CANCELED);
        finish();
    }
}