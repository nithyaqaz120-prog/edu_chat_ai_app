import 'dart:convert';
import 'package:http/http.dart' as http;


/// A small wrapper around the Generative Language API.
///
/// Notes:
/// - The app previously used a model/endpoint that returned HTTP 404.
///   The API may change model names and supported methods; when a 404
///   happens we call ListModels and return a helpful message with the
///   available models so you can pick a supported one.
class AIService1 {
 final String apiKey;
 final String model;


 /// Create service with an API key and optional model name. The model
 /// should be something visible in the ListModels output (for example
 /// "models/text-bison-001" or other supported model names.)
 AIService1(this.apiKey, {String model = 'gemini-1.5-flash'})
     : model = model.startsWith('models/')
           ? model.substring('models/'.length)
           : model;


 /// Calls the models list endpoint and returns a readable list of model names
 /// or a short error message if the call fails.
 Future<String> listModels() async {
   final url =
       'https://generativelanguage.googleapis.com/v1beta/models?key=$apiKey';
   try {
     final resp = await http.get(Uri.parse(url));
     if (resp.statusCode == 200) {
       final data = jsonDecode(resp.body);
       final models = data['models'] as List<dynamic>?;
       if (models == null || models.isEmpty) {
         return 'No models found in ListModels response.';
       }
       final names =
           models.map((m) => m['name'] ?? m['model'] ?? m.toString()).take(10);
       return 'Available models: ${names.join(', ')}';
     } else {
       return 'ListModels error ${resp.statusCode}: ${resp.body}';
     }
   } catch (e) {
     return 'ListModels exception: $e';
   }
 }


 /// Send a prompt to the configured model and return text output.
 ///
 /// This method is robust to several response shapes and will return
 /// a helpful message if the model or endpoint isn't available.
 ///
 /// [conversationHistory] is a list of previous messages in the format:
 /// [{'role': 'user'/'model', 'parts': [{'text': '...'}]}, ...]
 Future<String> getAIResponse(String prompt, {List<Map<String, dynamic>>? conversationHistory}) async {
   // Use v1 endpoint and the configured model name. The caller must
   // ensure `model` is a supported model name for the endpoint.
   final url =
       'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey';


   try {
     // Build contents list: include a short system instruction to encourage
     // concise answers (~200 words) and include conversation history if provided.
     // We add the system instruction first so the model prefers shorter, complete
     // responses. The caller's prompt is added as the final user message.
     final currentDate = DateTime.now();
     final formattedDate = '${currentDate.month.toString().padLeft(2, '0')} - '
    '${currentDate.day.toString().padLeft(2, '0')} - '
    '${currentDate.year}';

     final systemInstruction = {
       'role': 'user',
       'parts': [
         {
           'text': 'System instruction: Assume the current date is $formattedDate. Please keep responses concise and informative. Maximum 200 words. '
               'Shorter replies are fine as long as answers are complete. Avoid leaving answers half-finished and do not cut off mid-sentence.'
         }
       ]
     };


     // Build contents list: include conversation history if provided
     final contents = <Map<String, dynamic>>[];
     contents.add(systemInstruction);
     if (conversationHistory != null && conversationHistory.isNotEmpty) {
       contents.addAll(conversationHistory);
     }
     contents.add({'role': 'user', 'parts': [{'text': prompt}]});


     final response = await http.post(
       Uri.parse(url),
       headers: {
         'Content-Type': 'application/json',
       },
       // Gemini models expect the request in contents/parts format
       body: jsonEncode({
         'contents': contents
       }),
     );


     if (response.statusCode == 200) {
       final data = jsonDecode(response.body);


       // Try several common locations for the generated text.
       String? text;
       // 1) Newer style: 'candidates' -> [0] -> 'content' -> 'parts' -> [0] -> 'text'
       text = (data['candidates'] as List?)?.isNotEmpty == true
           ? (data['candidates'][0]['content']?['parts'] as List?)
                       ?.isNotEmpty ==
                   true
               ? data['candidates'][0]['content']['parts'][0]['text']
                   as String?
               : null
           : null;


       // 2) Older/alternate style: 'output' or 'result' fields
       text ??= data['output']?['text'] as String?;
       text ??= (data['results'] as List?)?.isNotEmpty == true
           ? data['results'][0]['output']?.toString()
           : null;


       // 3) Fallback: try to find any string in the JSON (best-effort)
       if (text == null) {
         // Look for any 'text' fields deep in the structure
         String? deepFind(dynamic node) {
           if (node is String) return null;
           if (node is Map) {
             if (node.containsKey('text') && node['text'] is String) {
               return node['text'] as String;
             }
             for (final v in node.values) {
               final found = deepFind(v);
               if (found != null) return found;
             }
           } else if (node is List) {
             for (final v in node) {
               final found = deepFind(v);
               if (found != null) return found;
             }
           }
           return null;
         }


         text = deepFind(data);
       }


       if (text != null && text.isNotEmpty) {
         final cleaned = text.trim();
         // If the model produced more than 200 words, ask the model to
         // summarize its own output into <=200 words (two-step flow).
         final wordCount = cleaned.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
         if (wordCount > 200) {
           try {
             final summary = await _summarizeToMaxWords(cleaned, maxWords: 200);
             return summary.trim();
           } catch (e) {
             // If summarization fails for any reason, fall back to a safe local
             // truncation that preserves sentences when possible.
             return _shortenToMaxWordsPreservingSentences(cleaned, maxWords: 200);
           }
         }


         return cleaned;
       }


       return '⚠️ No response text found in model response.';
     } else if (response.statusCode == 404) {
       // Model not found for the requested method/version. Call listModels
       final list = await listModels();
       return 'AI error 404: model "$model" not found or not supported for this method.\n\n$list';
     } else {
       return 'AI error ${response.statusCode}: ${response.body}';
     }
   } catch (e) {
     return 'AI exception: $e';
   }
 }


 /// Shorten [text] to be at most [maxWords] while avoiding cutting mid-sentence.
 /// Prefer to cut at the last sentence end that keeps the reply <= maxWords.
 /// If no sentence boundary is available before the limit, fall back to a
 /// hard word cut at [maxWords] and append an ellipsis.
 String _shortenToMaxWordsPreservingSentences(String text, {int maxWords = 200}) {
   if (text.trim().isEmpty) return text;


   final words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
   if (words.length <= maxWords) return text;


   // Find all sentence end indices
   final sentenceEndRegexp = RegExp(r'[.!?]');
   int? bestPos;
   int bestWordCount = 0;
   for (final m in sentenceEndRegexp.allMatches(text)) {
     final pos = m.end;
     final prefix = text.substring(0, pos);
     final wc = prefix.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
     if (wc <= maxWords && wc > bestWordCount) {
       bestWordCount = wc;
       bestPos = pos;
     }
   }


   if (bestPos != null && bestPos > 0) {
     final truncated = text.substring(0, bestPos).trim();
     return truncated;
   }


   // Fallback: cut at maxWords words
   final truncatedWords = words.take(maxWords).toList();
   return '${truncatedWords.join(' ')}…';
 }


 /// Ask the model to summarize [text] into at most [maxWords] words.
 /// Returns the summarized text or throws on unexpected errors.
 Future<String> _summarizeToMaxWords(String text, {int maxWords = 200}) async {
   final url = 'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey';


   // System instruction to the model to summarize the provided content.
   final system = {
     'role': 'user',
     'parts': [
       {
         'text': 'Instruction: You will be given text that was just generated. Produce a concise, informative summary of the text in no more than $maxWords words. Preserve the key points and do not introduce new facts. Keep complete sentences and avoid cutting mid-sentence.'
       }
     ]
   };


   // The user message contains the original text to summarize.
   final user = {
     'role': 'user',
     'parts': [
       {'text': 'Summarize the following text to at most $maxWords words:\n\n$text'}
     ]
   };


   final body = jsonEncode({'contents': [system, user]});


   final resp = await http.post(
     Uri.parse(url),
     headers: {'Content-Type': 'application/json'},
     body: body,
   );


   if (resp.statusCode == 200) {
     final data = jsonDecode(resp.body);


     // Try to extract generated text (reuse parsing logic from getAIResponse)
     String? textOut;
     textOut = (data['candidates'] as List?)?.isNotEmpty == true
         ? (data['candidates'][0]['content']?['parts'] as List?)?.isNotEmpty ==
                 true
             ? data['candidates'][0]['content']['parts'][0]['text'] as String?
             : null
         : null;


     textOut ??= data['output']?['text'] as String?;
     textOut ??= (data['results'] as List?)?.isNotEmpty == true
         ? data['results'][0]['output']?.toString()
         : null;


     if (textOut == null) {
       // Deep search fallback
       String? deepFind(dynamic node) {
         if (node is String) return null;
         if (node is Map) {
           if (node.containsKey('text') && node['text'] is String) {
             return node['text'] as String;
           }
           for (final v in node.values) {
             final found = deepFind(v);
             if (found != null) return found;
           }
         } else if (node is List) {
           for (final v in node) {
             final found = deepFind(v);
             if (found != null) return found;
           }
         }
         return null;
       }


       textOut = deepFind(data);
     }


     if (textOut != null && textOut.isNotEmpty) {
       final cleaned = textOut.trim();
       // If for some reason the summary still exceeds the maxWords, fall back
       // to a local truncation.
       final wc = cleaned.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
       if (wc <= maxWords) return cleaned;
       return _shortenToMaxWordsPreservingSentences(cleaned, maxWords: maxWords);
     }


     throw Exception('No summary text found in model response.');
   } else {
     throw Exception('Summarization request failed ${resp.statusCode}: ${resp.body}');
   }
 }
}



