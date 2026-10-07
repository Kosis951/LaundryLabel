import UIKit

enum AnalyzerError: LocalizedError {
    case missingKey
    case invalidKey
    case imageEncoding
    case refused
    case truncated
    case api(String)
    case badResponse

    var errorDescription: String? {
        switch self {
        case .missingKey: "Nejdřív v nastavení zadej API klíč."
        case .invalidKey: "API klíč není platný. Zkontroluj ho v nastavení."
        case .imageEncoding: "Fotku se nepodařilo zpracovat."
        case .refused: "Model odmítl fotku zpracovat. Zkus jinou."
        case .truncated: "Odpověď byla příliš dlouhá. Zkus to znovu."
        case .api(let message): message
        case .badResponse: "Server vrátil neočekávanou odpověď."
        }
    }
}

/// Pošle fotku štítku do Claude API a vrátí strukturované pokyny k údržbě.
struct LabelAnalyzer {
    private static let endpoint = URL(string: "https://api.anthropic.com/v1/messages")!
    private static let model = "claude-opus-5-5"
    private static let maxImageSide: CGFloat = 1568

    private static let systemPrompt = """
    Jsi odborník na symboly údržby textilu (GINETEX / ISO 3758). Dostaneš fotku \
    štítku z oblečení. Přečti z něj symboly údržby i tištěný text (složení \
    materiálu, slovní pokyny) a česky vysvětli, jak se o kus oblečení starat.

    Pravidla:
    - Vycházej jen z toho, co je na štítku skutečně vidět. Když symbol pro danou \
    kategorii chybí nebo je nečitelný, dej status "unknown" a nehádej.
    - Dívej se na detaily: počet teček (teplota), čárky pod vaničkou nebo \
    kolečkem (šetrný / velmi šetrný program), přeškrtnutí (zákaz), ruku ve \
    vaničce (ruční praní), písmena v kolečku (P, F, W).
    - status: "allowed" = lze bez omezení, "caution" = lze s omezením (nízká \
    teplota, šetrný program, jen ruční praní…), "forbidden" = zakázáno, \
    "unknown" = na štítku to není.
    - headline: velmi krátce, např. "Max. 40 °C, šetrný program" nebo "Nesušit \
    v sušičce". detail: jedna až dvě věty, co to prakticky znamená.
    - summary: jedna až dvě věty shrnující to nejdůležitější.
    - material: složení ze štítku, jinak prázdný řetězec.
    - tips: nanejvýš tři praktické tipy vyplývající ze štítku a materiálu, \
    klidně žádný.
    - Pokud na fotce není štítek s pokyny k údržbě, nastav label_found na false, \
    do summary napiš, co je špatně (rozmazané, moc daleko, není to štítek), a \
    všem kategoriím dej status "unknown".
    """

    func analyze(image: UIImage, apiKey: String) async throws -> CareResult {
        guard !apiKey.isEmpty else { throw AnalyzerError.missingKey }
        guard let jpeg = Self.jpegData(from: image) else { throw AnalyzerError.imageEncoding }

        let body: [String: Any] = [
            "model": Self.model,
            "max_tokens": 16000,
            "system": Self.systemPrompt,
            "output_config": [
                "effort": "medium",
                "format": ["type": "json_schema", "schema": Self.schema],
            ],
            // Když by bezpečnostní filtr požadavek odmítl, API ho samo zkusí na záložním modelu.
            "fallbacks": "default",
            "messages": [[
                "role": "user",
                "content": [
                    [
                        "type": "image",
                        "source": [
                            "type": "base64",
                            "media_type": "image/jpeg",
                            "data": jpeg.base64EncodedString(),
                        ],
                    ],
                    ["type": "text", "text": "Jak se mám o tohle oblečení starat?"],
                ],
            ]],
        ]

        var request = URLRequest(url: Self.endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
        request.setValue("server-side-fallback-2026-07-01", forHTTPHeaderField: "anthropic-beta")
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw AnalyzerError.badResponse }

        guard http.statusCode == 200 else {
            if http.statusCode == 401 { throw AnalyzerError.invalidKey }
            let apiError = try? JSONDecoder().decode(APIErrorResponse.self, from: data)
            switch http.statusCode {
            case 429: throw AnalyzerError.api("Příliš mnoho požadavků, zkus to za chvíli.")
            case 500...: throw AnalyzerError.api("Služba je teď přetížená, zkus to za chvíli.")
            default: throw AnalyzerError.api(apiError?.error.message ?? "Chyba \(http.statusCode).")
            }
        }

        let message = try JSONDecoder().decode(MessageResponse.self, from: data)
        if message.stopReason == "refusal" { throw AnalyzerError.refused }
        if message.stopReason == "max_tokens" { throw AnalyzerError.truncated }
        guard let text = message.content.first(where: { $0.type == "text" })?.text,
              let result = try? JSONDecoder().decode(CareResult.self, from: Data(text.utf8))
        else { throw AnalyzerError.badResponse }
        return result
    }

    /// Zmenší fotku na rozumnou velikost a srovná orientaci.
    private static func jpegData(from image: UIImage) -> Data? {
        let longest = max(image.size.width, image.size.height)
        guard longest > 0 else { return nil }
        let scale = min(1, maxImageSide / longest)
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return resized.jpegData(compressionQuality: 0.85)
    }

    private static let careItemSchema: [String: Any] = [
        "type": "object",
        "properties": [
            "status": ["type": "string", "enum": ["allowed", "caution", "forbidden", "unknown"]],
            "headline": ["type": "string"],
            "detail": ["type": "string"],
        ],
        "required": ["status", "headline", "detail"],
        "additionalProperties": false,
    ]

    private static let schema: [String: Any] = [
        "type": "object",
        "properties": [
            "label_found": ["type": "boolean"],
            "summary": ["type": "string"],
            "material": ["type": "string"],
            "washing": careItemSchema,
            "bleaching": careItemSchema,
            "tumble_drying": careItemSchema,
            "natural_drying": careItemSchema,
            "ironing": careItemSchema,
            "professional_cleaning": careItemSchema,
            "tips": ["type": "array", "items": ["type": "string"]],
        ],
        "required": [
            "label_found", "summary", "material", "washing", "bleaching", "tumble_drying",
            "natural_drying", "ironing", "professional_cleaning", "tips",
        ],
        "additionalProperties": false,
    ]
}

private struct MessageResponse: Decodable {
    struct Block: Decodable {
        let type: String
        let text: String?
    }

    let content: [Block]
    let stopReason: String?

    enum CodingKeys: String, CodingKey {
        case content
        case stopReason = "stop_reason"
    }
}

private struct APIErrorResponse: Decodable {
    struct Detail: Decodable {
        let message: String
    }

    let error: Detail
}
