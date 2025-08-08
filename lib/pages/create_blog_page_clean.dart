import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter/foundation.dart';
import '../services/blog_service.dart';

class CreateBlogPage extends StatefulWidget {
  final Map<String, dynamic>? blog; // Düzenlenecek blog (opsiyonel)
  
  const CreateBlogPage({Key? key, this.blog}) : super(key: key);
  
  @override
  _CreateBlogPageState createState() => _CreateBlogPageState();
}
