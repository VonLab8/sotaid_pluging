package com.sotaid.nfc_reader;

import android.app.Activity;
import android.content.Intent;
import android.media.MediaPlayer;
import android.os.Build;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.util.Log;
import android.widget.Toast;

import androidx.annotation.NonNull;


import com.sotaid.nfc_reader.model.AdditionalPersonDetails;
import com.sotaid.nfc_reader.model.EDocument;
import com.sotaid.nfc_reader.model.PersonDetails;
import com.sotaid.nfc_reader.util.CountryUtil;
import com.sotaid.nfc_reader.util.DateUtil;
import com.sotaid.nfc_reader.util.Image;
import com.sotaid.nfc_reader.util.ImageUtil;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import io.flutter.plugin.common.MethodChannel.MethodCallHandler;
import io.flutter.plugin.common.MethodChannel.Result;
import io.flutter.embedding.engine.plugins.activity.ActivityAware;
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;

import static org.jmrtd.PassportService.DEFAULT_MAX_BLOCKSIZE;
import static org.jmrtd.PassportService.NORMAL_MAX_TRANCEIVE_LENGTH;

import android.nfc.NfcAdapter;
import android.nfc.Tag;
import android.nfc.tech.IsoDep;
import android.os.Bundle;
import android.view.View;

import androidx.activity.result.ActivityResultLauncher;

import com.google.android.material.snackbar.Snackbar;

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

import java.io.IOException;
import java.security.Security;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collection;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** NfcReaderPlugin */
public class NfcReaderPlugin implements FlutterPlugin, MethodCallHandler, ActivityAware {
  /// The MethodChannel that will the communication between Flutter and native Android
  ///
  /// This local reference serves to register the plugin with the Flutter Engine and unregister it
  /// when the Flutter Engine is detached from the Activity
  private MethodChannel channel;
  private MethodChannel.Result pendingResult;

  private Activity activity;
  public static final String MRZ_RESULT = "MRZ_RESULT";
  private static final String DOCUMENT_TYPE = "document_type";
  private MRZInfo mrzInfo;
  private String documentType;

  private EDocument eDocument;
  private ActivityResultLauncher<Intent> videoLauncher;
  private NfcAdapter adapter;
  private IsoDep isoDep;
  private static final String TAG = NfcReaderPlugin.class.getSimpleName();

  @Override
  public void onAttachedToEngine(@NonNull FlutterPluginBinding flutterPluginBinding) {
    Log.d(TAG, "NfcReaderPlugin.onAttachedToEngine called");
    channel = new MethodChannel(flutterPluginBinding.getBinaryMessenger(), "nfc_reader");
    channel.setMethodCallHandler(this);
    Log.d(TAG, "NfcReaderPlugin method channel set up with name: nfc_reader");
  }

  @Override
  public void onMethodCall(@NonNull MethodCall call, @NonNull Result result) {
    try {
      pendingResult = result;
      documentType = call.argument("document_type");
      
      // Validate document type
      if (documentType == null || documentType.isEmpty()) {
        result.error("INVALID_DOCUMENT_TYPE", "Document type is required", null);
        return;
      }
      
      // Check if activity is available
      if (activity == null) {
        result.error("ACTIVITY_NULL", "Activity is not available", null);
        return;
      }
      
      // Check if NFC adapter is available
      if (adapter == null) {
        result.error("NFC_NOT_AVAILABLE", "NFC is not available on this device", null);
        return;
      }
      
      Intent intent = new Intent(activity, NfcReaderActivity.class);
      intent.putExtra(DOCUMENT_TYPE, documentType);
      
      activity.startActivityForResult(intent, 123);
      
    } catch (Exception e) {
      Log.e(TAG, "Error in onMethodCall: " + e.getMessage(), e);
      result.error("METHOD_CALL_ERROR", "Error processing method call: " + e.getMessage(), null);
    }
  }

  @Override
  public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
    channel.setMethodCallHandler(null);
  }

  // ---- ActivityAware ----
  @Override
  public void onAttachedToActivity(@NonNull ActivityPluginBinding binding) {
    activity = binding.getActivity();
    adapter = NfcAdapter.getDefaultAdapter(activity);
    binding.addActivityResultListener((requestCode, resultCode, data) -> {
      if (requestCode == 123 && resultCode == Activity.RESULT_OK) {
        mrzInfo = (MRZInfo) data.getSerializableExtra(MRZ_RESULT);
        startNFC();
        //channel.invokeMethod("onNfcResult", document);
        return true;
      }
      return false;
    });
  }

  @Override
  public void onDetachedFromActivityForConfigChanges() {
    activity = null;
  }

  @Override
  public void onReattachedToActivityForConfigChanges(@NonNull ActivityPluginBinding binding) {
    activity = binding.getActivity();
  }
  private void vibrate() {
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      ((Vibrator) activity.getSystemService(Activity.VIBRATOR_SERVICE)).vibrate(VibrationEffect.createOneShot(150, 10));
    } else {
      Vibrator v = (Vibrator) activity.getSystemService(Activity.VIBRATOR_SERVICE);
      v.vibrate(200);
    }
  }

  private void playSinglePing() {
    MediaPlayer mp = MediaPlayer.create(activity, com.sotaid.android.R.raw.notification_decorative_02);
    mp.start();
  }

  private void playDoublePing() {
    MediaPlayer mp = MediaPlayer.create(activity, com.sotaid.android.R.raw.notification_decorative_01);
    mp.start();
  }
  private void startNFC() {
    Security.insertProviderAt(new org.bouncycastle.jce.provider.BouncyCastleProvider(), 1);
    enableReaderMode();
  }

  @Override
  public void onDetachedFromActivity() {
    disableReaderMode();
    activity = null;
  }
  private void enableReaderMode() {
    if (adapter != null) {
      adapter.enableReaderMode(activity, tag -> onTagDiscovered(tag),
              NfcAdapter.FLAG_READER_NFC_A |
                      NfcAdapter.FLAG_READER_NFC_B |
                      NfcAdapter.FLAG_READER_NFC_F |
                      NfcAdapter.FLAG_READER_NFC_V | NfcAdapter.FLAG_READER_SKIP_NDEF_CHECK,
              new Bundle());
      Map<String, Object> event = new HashMap<>();
      //Placez le téléphone sur le document. Ne déplacez ni le document ni le téléphone pendant la lecture.
      //channel.invokeMethod("onNfcScan",event);
    }
  }

  private void disableReaderMode() {
    if (adapter != null) {
      adapter.disableReaderMode(activity);
      try {
        if (isoDep != null && isoDep.isConnected()) {
          isoDep.close();
        }
      } catch (IOException e) {
        Log.e("NFC_PLUGIN", "Erreur fermeture IsoDep", e);
      }
      isoDep = null;
    }
  }
  protected void onResume() {
    if (adapter != null && pendingResult != null) {
      enableReaderMode();
    }
  }

  protected void onPause() {
    if (adapter != null) {
      disableReaderMode();
    }
  }
  private void onTagDiscovered(Tag tag) {
    if (Arrays.asList(tag.getTechList()).contains("android.nfc.tech.IsoDep")) {
      Map<String, Object> event = new HashMap<>();
      //Lecture du document. Ne déplacez ni le document ni le téléphone pendant la lecture.
      //channel.invokeMethod("onNfcRead", event);
      playSinglePing();
      try {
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

        if ("I".equals(mrzInfo.getDocumentCode())) {
          docType = "id_card";
        } else if ("P".equals(mrzInfo.getDocumentCode())) {
          docType = "passport";
        }

        personDetails.setDocumentType(docType);
        personDetails.setDocumentCountry(CountryUtil.getCountryAlpha2CodeFromCode(personDetails.getNationality()));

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
          Image image = ImageUtil.getImage(activity, faceImageInfo);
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
        eDocument.setDocType(docType);
        eDocument.setPersonDetails(personDetails);
        eDocument.setAdditionalPersonDetails(additionalPersonDetails);
        playDoublePing();
        vibrate();
        isoDep.close();
        disableReaderMode();
        if (pendingResult != null) {

          // Convert PersonDetails to Map for Flutter using a more direct approach
          Map<String, Object> resultMap = new HashMap<>();
          
          // Add all the fields directly to avoid Gson type issues
          resultMap.put("name", personDetails.getName());
          resultMap.put("surname", personDetails.getSurname());
          resultMap.put("personal_number", personDetails.getPersonalNumber());
          resultMap.put("gender", personDetails.getGender());
          resultMap.put("date_of_birth", personDetails.getDateOfBirth());
          resultMap.put("date_of_expiry", personDetails.getDateOfExpiry());
          resultMap.put("document_number", personDetails.getDocumentNumber());
          resultMap.put("nationality", personDetails.getNationality());
          resultMap.put("issuer_authority", personDetails.getIssuerAuthority());
          resultMap.put("document_type", personDetails.getDocumentType());
          resultMap.put("document_country", personDetails.getDocumentCountry());
          resultMap.put("faceImageBase64", personDetails.getFaceImageBase64());
          resultMap.put("portraitImageBase64", personDetails.getPortraitImageBase64());
          resultMap.put("signatureBase64", personDetails.getSignatureBase64());

          pendingResult.success(resultMap);
        }
      } catch (Exception e) {
        Log.w(TAG, e);
        playDoublePing();
        vibrate();
        //channel.invokeMethod("onNfcScan", event);
      }
    }
  }
}
