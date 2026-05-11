class BlogPost {
  final int id;
  final String cat;
  final String tag;
  final String tBg;
  final String tClr;
  final String tBd;
  final int sceneIdx;
  final String time;
  final String title;
  final String excerpt;
  final String track;
  final String audioUrl;
  final String author;
  final String authorTitle;
  final List<BlogBodyItem> body;

  const BlogPost({
    required this.id,
    required this.cat,
    required this.tag,
    required this.tBg,
    required this.tClr,
    required this.tBd,
    required this.sceneIdx,
    required this.time,
    required this.title,
    required this.excerpt,
    required this.track,
    required this.audioUrl,
    required this.author,
    required this.authorTitle,
    required this.body,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'cat': cat,
    'tag': tag,
    'tBg': tBg,
    'tClr': tClr,
    'tBd': tBd,
    'sceneIdx': sceneIdx,
    'time': time,
    'title': title,
    'excerpt': excerpt,
    'track': track,
    'audioUrl': audioUrl,
    'author': author,
    'author_title': authorTitle,
    'body': body.map((item) => item.toJson()).toList(),
  };

  factory BlogPost.fromJson(Map<String, dynamic> json) => BlogPost(
    id: (json['id'] as num?)?.toInt() ?? 0,
    cat: json['cat']?.toString() ?? '',
    tag: json['tag']?.toString() ?? '',
    tBg: json['tBg']?.toString() ?? '',
    tClr: json['tClr']?.toString() ?? '',
    tBd: json['tBd']?.toString() ?? '',
    sceneIdx: (json['sceneIdx'] as num?)?.toInt() ?? 0,
    time: json['time']?.toString() ?? '',
    title: json['title']?.toString() ?? '',
    excerpt: json['excerpt']?.toString() ?? '',
    track: json['track']?.toString() ?? '',
    audioUrl: json['audioUrl']?.toString() ?? '',
    author: json['author']?.toString() ?? '',
    authorTitle: json['author_title']?.toString() ?? '',
    body: (json['body'] as List<dynamic>? ?? const <dynamic>[])
        .whereType<Map<String, dynamic>>()
        .map(BlogBodyItem.fromJson)
        .toList(),
  );

  @override
  String toString() => 'BlogPost(id: $id, title: $title, cat: $cat)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BlogPost && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}

class BlogBodyItem {
  final String t;
  final String tx;

  const BlogBodyItem({required this.t, required this.tx});

  Map<String, dynamic> toJson() => {'t': t, 'tx': tx};

  factory BlogBodyItem.fromJson(Map<String, dynamic> json) => BlogBodyItem(
    t: json['t']?.toString() ?? '',
    tx: json['tx']?.toString() ?? '',
  );
}
