package co.edu.unal.lenguare.service;

import co.edu.unal.lenguare.dto.Dtos.Segmento;
import co.edu.unal.lenguare.dto.Dtos.TraduccionResponse;
import co.edu.unal.lenguare.model.vista.VistaDiccionario;
import org.springframework.stereotype.Service;

import java.text.Normalizer;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Traducción palabra por palabra apoyada en sp_traducir. Divide el texto en
 * palabras y, de izquierda a derecha, prueba primero frases de hasta 3
 * palabras (p. ej. "uma kiwe") y luego la palabra sola.
 */
@Service
public class TraductorService {

    private static final int MAX_PALABRAS_FRASE = 3;
    private static final int MAX_PALABRAS_TEXTO = 40;
    /** Letras (incluidas ʉ, ë, š...), números, apóstrofos y guiones internos. */
    private static final Pattern PALABRA = Pattern.compile("[\\p{L}\\p{M}\\p{N}'’-]+");

    private final BaseDatosService bd;

    public TraductorService(BaseDatosService bd) {
        this.bd = bd;
    }

    public TraduccionResponse traducir(String texto, Integer idLengua, String direccion) {
        String dir = "ind".equalsIgnoreCase(direccion) ? "ind" : "es";
        List<String> palabras = new ArrayList<>();
        Matcher m = PALABRA.matcher(texto == null ? "" : texto);
        while (m.find() && palabras.size() < MAX_PALABRAS_TEXTO) {
            palabras.add(m.group());
        }

        List<Segmento> segmentos = new ArrayList<>();
        int i = 0;
        while (i < palabras.size()) {
            int consumidas = 1;
            List<VistaDiccionario> opciones = List.of();
            // Frases largas primero; solo se aceptan si coinciden exactamente.
            for (int n = Math.min(MAX_PALABRAS_FRASE, palabras.size() - i); n >= 2; n--) {
                String frase = String.join(" ", palabras.subList(i, i + n));
                List<VistaDiccionario> exactas = bd.traducir(frase, idLengua, dir).stream()
                        .filter(v -> normal(campo(v, dir)).equals(normal(frase)))
                        .toList();
                if (!exactas.isEmpty()) {
                    opciones = exactas;
                    consumidas = n;
                    break;
                }
            }
            String fragmento = String.join(" ", palabras.subList(i, i + consumidas));
            if (consumidas == 1 && "es".equals(dir) && FUNCIONALES.contains(normal(fragmento))) {
                segmentos.add(new Segmento(fragmento, List.of(), true));
                i++;
                continue;
            }
            if (consumidas == 1) {
                opciones = palabraSola(fragmento, idLengua, dir);
            }
            segmentos.add(new Segmento(fragmento, opciones, false));
            i += consumidas;
        }
        return new TraduccionResponse(texto, dir, idLengua, segmentos);
    }

    /**
     * Una palabra: primero coincidencia exacta; en español prueba también el
     * singular (lunas -> luna). La coincidencia por prefijo de sp_traducir solo
     * se acepta en palabras de 4 letras o más, para que "y" no traduzca "yo".
     */
    private List<VistaDiccionario> palabraSola(String palabra, Integer idLengua, String dir) {
        List<VistaDiccionario> r = bd.traducir(palabra, idLengua, dir);
        List<VistaDiccionario> exactas = exactas(r, palabra, dir);
        if (!exactas.isEmpty()) {
            return exactas;
        }
        if ("es".equals(dir)) {
            String n = normal(palabra);
            for (String singular : List.of(n.endsWith("es") ? n.substring(0, n.length() - 2) : "",
                                           n.endsWith("s") ? n.substring(0, n.length() - 1) : "")) {
                if (singular.length() >= 2) {
                    List<VistaDiccionario> s = exactas(bd.traducir(singular, idLengua, dir), singular, dir);
                    if (!s.isEmpty()) {
                        return s;
                    }
                }
            }
        }
        return normal(palabra).length() >= 4 ? r : List.of();
    }

    private static List<VistaDiccionario> exactas(List<VistaDiccionario> lista, String palabra, String dir) {
        String n = normal(palabra);
        return lista.stream().filter(v -> normal(campo(v, dir)).equals(n)).toList();
    }

    /** Artículos, preposiciones y conjunciones del español que no se buscan. */
    private static final Set<String> FUNCIONALES = Set.of(
            "el", "la", "los", "las", "lo", "un", "una", "unos", "unas", "y", "e", "o", "u", "ni",
            "de", "del", "al", "a", "en", "con", "por", "para", "sin", "que", "se", "su", "sus");

    private static String campo(VistaDiccionario v, String dir) {
        return "ind".equals(dir) ? v.getEscrito() : v.getTraduccion();
    }

    /** Igual que la intercalación ai_ci de MySQL: sin tildes y en minúsculas. */
    private static String normal(String s) {
        if (s == null) {
            return "";
        }
        return Normalizer.normalize(s, Normalizer.Form.NFD)
                .replaceAll("\\p{M}", "")
                .toLowerCase(Locale.ROOT)
                .trim();
    }
}
