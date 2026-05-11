import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as parser;

Future<void> main() async {
  const sourceUrl = 'https://sobersynq.org/blog-page/';
  
  try {
    final response = await http.get(Uri.parse(sourceUrl));
    
    if (response.statusCode == 200) {
      final document = parser.parse(response.body);
      
      // Find div with id=cardGrid
      final cardGrid = document.getElementById('cardGrid');
      
      if (cardGrid == null) {
        print('Could not find element with id="cardGrid"');
        return;
      }
      
      // Get all divs with class=blog-card
      final blogCards = cardGrid.querySelectorAll('.blog-card');
      
      print('Found ${blogCards.length} blog cards');
      
      final List<Map<String, dynamic>> blogPosts = [];
      
      for (final card in blogCards) {
        // Extract data from each blog card
        // Adjust selectors based on actual HTML structure
        final titleElement = card.querySelector('h2, h3, .card-title, .blog-title');
        final descElement = card.querySelector('p, .card-description, .blog-description');
        final imageElement = card.querySelector('img');
        final linkElement = card.querySelector('a');
        final dateElement = card.querySelector('.date, .card-date, time');
        final categoryElement = card.querySelector('.category, .card-category');
        
        blogPosts.add({
          'title': titleElement?.text.trim() ?? '',
          'description': descElement?.text.trim() ?? '',
          'imageUrl': imageElement?.attributes['src'] ?? '',
          'link': linkElement?.attributes['href'] ?? '',
          'date': dateElement?.text.trim(),
          'category': categoryElement?.text.trim(),
        });
      }
      
      // Save to JSON file
      final outputFile = File(
        'lib/features/reading_hub/blog/data/blog_posts.json',
      );
      await outputFile.create(recursive: true);
      await outputFile.writeAsString(
        const JsonEncoder.withIndent('  ').convert(blogPosts),
      );
      
      print(
        'Blog data saved to lib/features/reading_hub/blog/data/blog_posts.json',
      );
      print(const JsonEncoder.withIndent('  ').convert(blogPosts));
    } else {
      print('Failed to fetch page: ${response.statusCode}');
    }
  } catch (e) {
    print('Error: $e');
  }
}
