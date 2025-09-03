package com.sotaid.nfc_reader.util;
import java.util.Locale;

public class CountryUtil {
    public static String getCountryNameFromCode(String alpha3Code) {
        if (alpha3Code == null || alpha3Code.length() != 3) return null;

        for (String iso : Locale.getISOCountries()) {
            Locale locale = new Locale("", iso);
            if (locale.getISO3Country().equalsIgnoreCase(alpha3Code)) {
                return locale.getDisplayCountry(Locale.FRENCH); // ou Locale.ENGLISH
            }
        }

        return alpha3Code; // fallback : retourne le code brut si non trouvé
    }

    public static String getCountryAlpha2CodeFromCode(String alpha3Code) {
        if (alpha3Code == null || alpha3Code.length() != 3) return null;

        for (String iso : Locale.getISOCountries()) {
            Locale locale = new Locale("", iso);
            if (locale.getISO3Country().equalsIgnoreCase(alpha3Code)) {
                return iso; // Alpha-2 code
            }
        }

        return alpha3Code; // fallback : retourne le code brut si non trouvé
    }
}
