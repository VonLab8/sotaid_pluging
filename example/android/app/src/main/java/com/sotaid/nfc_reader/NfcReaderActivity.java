package com.sotaid.nfc_reader;

import static org.jmrtd.PassportService.DEFAULT_MAX_BLOCKSIZE;
import static org.jmrtd.PassportService.NORMAL_MAX_TRANCEIVE_LENGTH;

import android.Manifest;
import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.graphics.Bitmap;
import android.media.MediaPlayer;
import android.nfc.NfcAdapter;
import android.nfc.Tag;
import android.nfc.tech.IsoDep;
import android.os.Build;
import android.os.Bundle;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.util.Log;
import android.view.View;
import android.widget.Button;
import android.widget.ImageView;
import android.widget.ProgressBar;
import android.widget.TextView;
import android.widget.Toast;

import androidx.activity.EdgeToEdge;
import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

import com.google.android.material.snackbar.Snackbar;
import com.google.gson.Gson;
import com.sotaid.android.R;
import com.sotaid.nfc_reader.model.AdditionalPersonDetails;
import com.sotaid.nfc_reader.model.EDocument;
import com.sotaid.nfc_reader.model.PersonDetails;
import com.sotaid.nfc_reader.util.DateUtil;
import com.sotaid.nfc_reader.util.Image;
import com.sotaid.nfc_reader.util.ImageUtil;

import net.sf.scuba.smartcards.CardFileInputStream;
import net.sf.scuba.smartcards.CardService;

import org.jmrtd.BACKey;
import org.jmrtd.BACKeySpec;
import org.jmrtd.PassportService;
import org.jmrtd.lds.CardSecurityFile;
import org.jmrtd.lds.PACEInfo;
import org.jmrtd.lds.SecurityInfo;
import org.jmrtd.lds.icao.DG11File;
import org.jmrtd.lds.icao.DG1File;
import org.jmrtd.lds.icao.DG2File;
import org.jmrtd.lds.icao.MRZInfo;
import org.jmrtd.lds.iso19794.FaceImageInfo;
import org.jmrtd.lds.iso19794.FaceInfo;

import java.security.Security;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.List;

public class NfcReaderActivity extends AppCompatActivity {
    private static final int REQUEST_CODE_PERMISSIONS = 10;
    private static final String[] REQUIRED_PERMISSIONS = new String[]{Manifest.permission.CAMERA,Manifest.permission.NFC};

    public static final String MRZ_RESULT = "MRZ_RESULT";
    private static final String DOCUMENT_TYPE = "document_type";
    private MRZInfo mrzInfo;
    private String documentType;

    private static final String TAG = NfcReaderActivity.class.getSimpleName();
    private NfcAdapter adapter;
    Button startButton;
    private View loadingLayout;
    private View resultLayout;
    private View mainLayout;
    private View scanLayout;
    private View nfcReadingLayout;

    private TextView tv_result;
    private ImageView iv_photo;
    private EDocument eDocument;
    private ActivityResultLauncher<Intent> videoLauncher;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        EdgeToEdge.enable(this);
        setContentView(R.layout.activity_nfc_reader);
        ViewCompat.setOnApplyWindowInsetsListener(findViewById(R.id.nfc_reader), (v, insets) -> {
            Insets systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            v.setPadding(systemBars.left, systemBars.top, systemBars.right, systemBars.bottom);
            return insets;
        });
        startButton = findViewById(R.id.button_start);
        loadingLayout = findViewById(R.id.loading_layout);
        resultLayout = findViewById(R.id.result_layout);
        mainLayout = findViewById(R.id.main_layout);
        scanLayout = findViewById(R.id.scan_layout);
        nfcReadingLayout = findViewById(R.id.nfc_reading_layout);
        tv_result = findViewById(R.id.tv_result);
        iv_photo = findViewById(R.id.iv_photo);
        documentType = getIntent().getStringExtra(DOCUMENT_TYPE);
        videoLauncher = registerForActivityResult(
                new ActivityResultContracts.StartActivityForResult(),
                result -> {
                    if (result.getResultCode() == Activity.RESULT_OK) {
                        Intent data = result.getData();
                        if (data != null) {
                            mrzInfo = (MRZInfo) data.getSerializableExtra(MRZ_RESULT);
                            // Show NFC reading page after MRZ is complete
                            showNfcReadingPage();
                        }
                    }
                }
        );
        startButton.setOnClickListener(v -> {
            // Start MRZ scanning
            startCamera();
        });
        findViewById(R.id.scan_action).setOnClickListener(v -> {
           startCamera();
        });
        findViewById(R.id.button_action).setOnClickListener(v -> {
            // Return the NFC reading result to the main app
            Intent resultIntent = new Intent();
            Gson gson = new Gson();
            String json = gson.toJson(eDocument);
            resultIntent.putExtra("document", json);
            setResult(RESULT_OK, resultIntent);
            finish();
        });
    }

    private boolean allPermissionsGranted() {
        for (String permission : REQUIRED_PERMISSIONS) {
            if (ContextCompat.checkSelfPermission(this, permission) != PackageManager.PERMISSION_GRANTED) {
                return false;
            }
        }
        return true;
    }

    @Override
    public void onRequestPermissionsResult(int requestCode, String[] permissions, int[] grantResults) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults);
        if (requestCode == REQUEST_CODE_PERMISSIONS) {
            if (allPermissionsGranted()) {
                startCamera();
            } else {
                Toast.makeText(this, "Permissions non accordées", Toast.LENGTH_SHORT).show();
                finish();
            }
        }
    }
    public void startCamera() {
        if (allPermissionsGranted()) {
            Intent intent = new Intent(NfcReaderActivity.this, MRZReaderActivity.class);
            intent.putExtra(DOCUMENT_TYPE, documentType);
            videoLauncher.launch(intent);
        } else {
            ActivityCompat.requestPermissions(this, REQUIRED_PERMISSIONS, REQUEST_CODE_PERMISSIONS);
        }
    }
    private void showNfcReadingPage() {
        // Hide all layouts
        scanLayout.setVisibility(View.GONE);
        mainLayout.setVisibility(View.GONE);
        loadingLayout.setVisibility(View.GONE);
        resultLayout.setVisibility(View.GONE);
        
        // Show NFC reading page
        nfcReadingLayout.setVisibility(View.VISIBLE);
        
        // Start NFC reading
        startNFC();
    }
    

    
    private void startNFC() {
        System.out.println("🔍 Starting NFC reading process...");
        adapter = NfcAdapter.getDefaultAdapter(this);
        Security.insertProviderAt(new org.bouncycastle.jce.provider.BouncyCastleProvider(), 1);
        if (adapter == null) {
            System.out.println("❌ NFC adapter is null - device doesn't support NFC");
            Toast.makeText(this, "NFC non pris en charge", Toast.LENGTH_LONG).show();
            finish();
            return;
        }
        
        if (adapter.isEnabled()) {
            System.out.println("✅ NFC adapter is enabled, starting reader mode...");
            // Enable NFC reader mode
            adapter.enableReaderMode(this, tag -> onTagDiscovered(tag),
                    NfcAdapter.FLAG_READER_NFC_A |
                            NfcAdapter.FLAG_READER_NFC_B |
                            NfcAdapter.FLAG_READER_NFC_F |
                            NfcAdapter.FLAG_READER_NFC_V | NfcAdapter.FLAG_READER_SKIP_NDEF_CHECK,
                    new Bundle());
            Toast.makeText(this, "Placez le téléphone sur le document NFC", Toast.LENGTH_LONG).show();
            System.out.println("✅ NFC reader mode enabled, waiting for tag...");
        } else {
            System.out.println("❌ NFC adapter is not enabled");
            Toast.makeText(this, "NFC n'est pas activé", Toast.LENGTH_LONG).show();
            finish();
        }
    }

    private void setResultToView(EDocument eDocument) {

        Bitmap image = ImageUtil.scaleImage(eDocument.getPersonDetails().getFaceImage());
        iv_photo.setImageBitmap(image);
        String result = "NAME: " + eDocument.getPersonDetails().getName() + "\n";
        result += "SURNAME: " + eDocument.getPersonDetails().getSurname() + "\n";
        result += "PERSONAL NUMBER: " + eDocument.getPersonDetails().getPersonalNumber() + "\n";
        result += "GENDER: " + eDocument.getPersonDetails().getGender() + "\n";
        result += "BIRTH DATE: " + eDocument.getPersonDetails().getDateOfBirth() + "\n";
        result += "EXPIRY DATE: " + eDocument.getPersonDetails().getDateOfExpiry() + "\n";
        result += "SERIAL NUMBER: " + eDocument.getPersonDetails().getDocumentNumber() + "\n";
        result += "NATIONALITY: " + eDocument.getPersonDetails().getNationality() + "\n";
        result += "DOC TYPE: " + eDocument.getDocType() + "\n";
        result += "ISSUER AUTHORITY: " + eDocument.getPersonDetails().getIssuerAuthority() + "\n";
        tv_result.setText(result);
        Snackbar.make(findViewById(android.R.id.content), "Lecture document réussie ✅", Snackbar.LENGTH_LONG).show();
    }

    private void vibrate() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            ((Vibrator) getSystemService(VIBRATOR_SERVICE)).vibrate(VibrationEffect.createOneShot(150, 10));
        } else {
            Vibrator v = (Vibrator) getSystemService(VIBRATOR_SERVICE);
            v.vibrate(200);
        }
    }

    /**
     * Sound files downloaded from Material Design Sounds
     * https://m2.material.io/design/sound/sound-resources.html
     */
    private void playSinglePing() {
        MediaPlayer mp = MediaPlayer.create(this, com.sotaid.android.R.raw.notification_decorative_02);
        mp.start();
    }

    private void playDoublePing() {
        MediaPlayer mp = MediaPlayer.create(this, com.sotaid.android.R.raw.notification_decorative_01);
        mp.start();
    }

    @Override
    protected void onResume() {
        super.onResume();
        System.out.println("🔍 NfcReaderActivity onResume()");
        enableReaderMode();
    }

    @Override
    protected void onPause() {
        super.onPause();
        System.out.println("🔍 NfcReaderActivity onPause()");
        disableReaderMode();
    }

    @Override
    protected void onDestroy() {
        super.onDestroy();
        System.out.println("🔍 NfcReaderActivity onDestroy()");
    }

    private void enableReaderMode() {
        if (adapter != null) {
            Log.d("NfcReaderActivityTAG", ":enable");
            Bundle options = new Bundle();
            adapter.enableReaderMode(this, this::onTagDiscovered,
                    NfcAdapter.FLAG_READER_NFC_A |
                            NfcAdapter.FLAG_READER_NFC_B |
                            NfcAdapter.FLAG_READER_NFC_F |
                            NfcAdapter.FLAG_READER_NFC_V | NfcAdapter.FLAG_READER_SKIP_NDEF_CHECK,
                    options);
        }
    }

    private void disableReaderMode() {
        if (adapter != null) {
            adapter.disableReaderMode(this);
        }
    }

    private void onTagDiscovered(Tag tag) {
        System.out.println("🔍 NFC tag discovered: " + Arrays.toString(tag.getTechList()));
        
        if (Arrays.asList(tag.getTechList()).contains("android.nfc.tech.IsoDep")) {
            System.out.println("✅ IsoDep technology found, starting passport reading...");
            playSinglePing();
            // Don't show loading layout - keep showing nfcReadingLayout
            // runOnUiThread(() -> {
            //     mainLayout.setVisibility(View.GONE);
            //     loadingLayout.setVisibility(View.VISIBLE);
            // });
            try {
                System.out.println("🔍 Creating BAC key with MRZ info...");
                eDocument = new EDocument();
                String docType = "other";
                PersonDetails personDetails = new PersonDetails();
                AdditionalPersonDetails additionalPersonDetails = new AdditionalPersonDetails();
                BACKeySpec bacKey = new BACKey(mrzInfo.getDocumentNumber(), mrzInfo.getDateOfBirth(), mrzInfo.getDateOfExpiry());
                IsoDep isoDep = IsoDep.get(tag);
                CardService cardService = CardService.getInstance(isoDep);
                cardService.open();

                PassportService service = new PassportService(cardService, NORMAL_MAX_TRANCEIVE_LENGTH, DEFAULT_MAX_BLOCKSIZE, true, false);
                service.open();

                boolean paceSucceeded = false;
                try {
                    CardSecurityFile cardSecurityFile = new CardSecurityFile(service.getInputStream(PassportService.EF_CARD_SECURITY));
                    Collection<SecurityInfo> securityInfoCollection = cardSecurityFile.getSecurityInfos();
                    for (SecurityInfo securityInfo : securityInfoCollection) {
                        if (securityInfo instanceof PACEInfo) {
                            PACEInfo paceInfo = (PACEInfo) securityInfo;
                            service.doPACE(bacKey, paceInfo.getObjectIdentifier(), PACEInfo.toParameterSpec(paceInfo.getParameterId()), null);
                            paceSucceeded = true;
                        }
                    }
                } catch (Exception e) {
                    Log.w(TAG, e);
                }

                service.sendSelectApplet(paceSucceeded);

                if (!paceSucceeded) {
                    try {
                        service.getInputStream(PassportService.EF_COM).read();
                    } catch (Exception e) {
                        service.doBAC(bacKey);
                    }
                }

                // -- Personal Details -- //
                CardFileInputStream dg1In = service.getInputStream(PassportService.EF_DG1);
                DG1File dg1File = new DG1File(dg1In);

                MRZInfo mrzInfo = dg1File.getMRZInfo();
                personDetails.setName(mrzInfo.getSecondaryIdentifier().replace("<", " ").trim());
                personDetails.setSurname(mrzInfo.getPrimaryIdentifier().replace("<", " ").trim());
                personDetails.setPersonalNumber(mrzInfo.getPersonalNumber());
                personDetails.setGender(mrzInfo.getGender().toString());
                personDetails.setDateOfBirth(DateUtil.convertFromMrzDate(mrzInfo.getDateOfBirth()));
                personDetails.setDateOfExpiry(DateUtil.convertFromMrzDate(mrzInfo.getDateOfExpiry()));
                personDetails.setDocumentNumber(mrzInfo.getDocumentNumber());
                personDetails.setNationality(mrzInfo.getNationality());
                personDetails.setIssuerAuthority(mrzInfo.getIssuingState());
                personDetails.setDocumentCountry(mrzInfo.getIssuingState()); // Document country is same as issuing state

                if ("I".equals(mrzInfo.getDocumentCode())) {
                    docType = "id_card";
                } else if ("P".equals(mrzInfo.getDocumentCode())) {
                    docType = "passport";
                }
                
                // Set document type in personDetails as well
                personDetails.setDocumentType(docType);

                // -- Face Image -- //
                CardFileInputStream dg2In = service.getInputStream(PassportService.EF_DG2);
                DG2File dg2File = new DG2File(dg2In);

                List<FaceInfo> faceInfos = dg2File.getFaceInfos();
                List<FaceImageInfo> allFaceImageInfos = new ArrayList<>();
                for (FaceInfo faceInfo : faceInfos) {
                    allFaceImageInfos.addAll(faceInfo.getFaceImageInfos());
                }

                if (!allFaceImageInfos.isEmpty()) {
                    FaceImageInfo faceImageInfo = allFaceImageInfos.iterator().next();
                    Image image = ImageUtil.getImage(NfcReaderActivity.this, faceImageInfo);
                    personDetails.setFaceImage(image.getBitmapImage());
                    personDetails.setFaceImageBase64(image.getBase64Image());
                }

                // -- Additional Details (if exist) -- //
                try {
                    CardFileInputStream dg11In = service.getInputStream(PassportService.EF_DG11);
                    DG11File dg11File = new DG11File(dg11In);

                    if (dg11File.getLength() > 0) {
                        additionalPersonDetails.setCustodyInformation(dg11File.getCustodyInformation());
                        additionalPersonDetails.setNameOfHolder(dg11File.getNameOfHolder());
                        additionalPersonDetails.setFullDateOfBirth(dg11File.getFullDateOfBirth());
                        additionalPersonDetails.setOtherNames(dg11File.getOtherNames());
                        additionalPersonDetails.setOtherValidTDNumbers(dg11File.getOtherValidTDNumbers());
                        additionalPersonDetails.setPermanentAddress(dg11File.getPermanentAddress());
                        additionalPersonDetails.setPersonalNumber(dg11File.getPersonalNumber());
                        additionalPersonDetails.setPersonalSummary(dg11File.getPersonalSummary());
                        additionalPersonDetails.setPlaceOfBirth(dg11File.getPlaceOfBirth());
                        additionalPersonDetails.setProfession(dg11File.getProfession());
                        additionalPersonDetails.setProofOfCitizenship(dg11File.getProofOfCitizenship());
                        additionalPersonDetails.setTag(dg11File.getTag());
                        additionalPersonDetails.setTagPresenceList(dg11File.getTagPresenceList());
                        additionalPersonDetails.setTelephone(dg11File.getTelephone());
                        additionalPersonDetails.setTitle(dg11File.getTitle());
                    }
                } catch (Exception e) {
                    Log.w(TAG, e);
                }

                /*
                // -- Fingerprint (if exist)-- //
                try {
                    CardFileInputStream dg3In = service.getInputStream(PassportService.EF_DG3);
                    DG3File dg3File = new DG3File(dg3In);

                    List<FingerInfo> fingerInfos = dg3File.getFingerInfos();
                    List<FingerImageInfo> allFingerImageInfos = new ArrayList<>();
                    for (FingerInfo fingerInfo : fingerInfos) {
                        allFingerImageInfos.addAll(fingerInfo.getFingerImageInfos());
                    }

                    List<Bitmap> fingerprintsImage = new ArrayList<>();

                    if (!allFingerImageInfos.isEmpty()) {

                        for (FingerImageInfo fingerImageInfo : allFingerImageInfos) {
                            Image image = ImageUtil.getImage(NfcReaderActivity.this, fingerImageInfo);
                            fingerprintsImage.add(image.getBitmapImage());
                        }

                        personDetails.setFingerprints(fingerprintsImage);

                    }
                } catch (Exception e) {
                    Log.w(TAG, e);
                }

                // -- Portrait Picture -- //
                try {
                    CardFileInputStream dg5In = service.getInputStream(PassportService.EF_DG5);
                    DG5File dg5File = new DG5File(dg5In);

                    List<DisplayedImageInfo> displayedImageInfos = dg5File.getImages();
                    if (!displayedImageInfos.isEmpty()) {
                        DisplayedImageInfo displayedImageInfo = displayedImageInfos.iterator().next();
                        Image image = ImageUtil.getImage(NfcReaderActivity.this, displayedImageInfo);
                        personDetails.setPortraitImage(image.getBitmapImage());
                        personDetails.setPortraitImageBase64(image.getBase64Image());
                    }
                } catch (Exception e) {
                    Log.w(TAG, e);
                }

                // -- Signature (if exist) -- //
                try {
                    CardFileInputStream dg7In = service.getInputStream(PassportService.EF_DG7);
                    DG7File dg7File = new DG7File(dg7In);

                    List<DisplayedImageInfo> signatureImageInfos = dg7File.getImages();
                    if (!signatureImageInfos.isEmpty()) {
                        DisplayedImageInfo displayedImageInfo = signatureImageInfos.iterator().next();
                        Image image = ImageUtil.getImage(NfcReaderActivity.this, displayedImageInfo);
                        personDetails.setPortraitImage(image.getBitmapImage());
                        personDetails.setPortraitImageBase64(image.getBase64Image());
                    }

                } catch (Exception e) {
                    Log.w(TAG, e);
                }

                // -- Document Public Key -- //
                try {
                    CardFileInputStream dg15In = service.getInputStream(PassportService.EF_DG15);
                    DG15File dg15File = new DG15File(dg15In);
                    PublicKey publicKey = dg15File.getPublicKey();
                    eDocument.setDocPublicKey(publicKey);
                } catch (Exception e) {
                    Log.w(TAG, e);
                }*/

                eDocument.setDocType(docType);
                eDocument.setPersonDetails(personDetails);
                eDocument.setAdditionalPersonDetails(additionalPersonDetails);
                System.out.println("✅ NFC document reading completed successfully!");
                runOnUiThread(() -> {
                    // Immediately return result to Flutter
                    Intent resultIntent = new Intent();
                    Gson gson = new Gson();
                    String json = gson.toJson(eDocument);
                    resultIntent.putExtra("document", json);
                    setResult(RESULT_OK, resultIntent);
                    finish();
                });
                playDoublePing();
                vibrate();
                isoDep.close();
                disableReaderMode();
            } catch (Exception e) {
                System.out.println("❌ Error during NFC reading: " + e.getMessage());
                Log.w(TAG, e);
                runOnUiThread(() -> {
                    // Show error and go back to main layout
                    nfcReadingLayout.setVisibility(View.GONE);
                    mainLayout.setVisibility(View.VISIBLE);

                    playDoublePing();
                    vibrate();
                    Snackbar.make(mainLayout, "Une erreur s'est produite pendant la lecture NFC", Snackbar.LENGTH_LONG).show();
                });
            }
        }
    }

}