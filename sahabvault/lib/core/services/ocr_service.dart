import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);

  Future<OcrResult> extractDocumentData(File file) async {
    final inputImage = InputImage.fromFile(file);
    final RecognizedText recognizedText = await textRecognizer.processImage(inputImage);
    final text = recognizedText.text.toUpperCase();
    
    // 1. Expiry Date Extraction
    final expiryRegex = RegExp(r'\b(0[1-9]|[12][0-9]|3[01])[-/.](0[1-9]|1[012])[-/.](20\d\d)\b');
    final match = expiryRegex.firstMatch(text);
    
    DateTime? expiryDate;
    if (match != null) {
      try {
        final day = int.parse(match.group(1)!);
        final month = int.parse(match.group(2)!);
        final year = int.parse(match.group(3)!);
        expiryDate = DateTime(year, month, day);
      } catch (e) {
        // parsing failed
      }
    }
    
    // 2. Document Classification
    String docType = 'OTHER';
    if (text.contains('PASSPORT')) {
      docType = 'PASSPORT';
    } else if (text.contains('VISA')) {
      docType = 'VISA';
    } else if (text.contains('EMIRATES ID') || text.contains('IDENTIFICATION')) {
      docType = 'ID';
    } else if (text.contains('CONTRACT') || text.contains('AGREEMENT')) {
      docType = 'CONTRACT';
    }

    // 3. Document Number Extraction (Basic)
    String? docNumber;
    final numRegex = RegExp(r'[A-Z0-9]{7,15}'); // Matches typical ID/Passport numbers
    final numMatch = numRegex.firstMatch(text);
    if (numMatch != null) {
      docNumber = numMatch.group(0);
    }

    // 4. Risk Level Calculation
    String riskLevel = 'LOW';
    if (expiryDate != null) {
      final daysUntilExpiry = expiryDate.difference(DateTime.now()).inDays;
      if (daysUntilExpiry < 30) {
        riskLevel = 'HIGH';
      } else if (daysUntilExpiry <= 90) {
        riskLevel = 'MEDIUM';
      }
    } else {
      // For demo: if no expiry found, assign a future date
      expiryDate = DateTime.now().add(const Duration(days: 120));
    }

    return OcrResult(
      extractedText: recognizedText.text,
      expiryDate: expiryDate,
      riskLevel: riskLevel,
      docType: docType,
      documentNumber: docNumber,
    );
  }

  void dispose() {
    textRecognizer.close();
  }
}

class OcrResult {
  final String extractedText;
  final DateTime? expiryDate;
  final String riskLevel;
  final String docType;
  final String? documentNumber;

  OcrResult({
    required this.extractedText,
    required this.expiryDate,
    required this.riskLevel,
    required this.docType,
    this.documentNumber,
  });
}
