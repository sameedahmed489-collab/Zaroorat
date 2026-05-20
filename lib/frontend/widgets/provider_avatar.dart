import 'package:flutter/material.dart';
import '../app_colors.dart';

class ProviderAvatar extends StatelessWidget {
  static String getFallbackPhoto(String name) {
    final lowerName = name.toLowerCase();
    final isFemale = lowerName.contains('ayesha') || 
                     lowerName.contains('fatima') || 
                     lowerName.contains('zara') || 
                     lowerName.contains('hina') || 
                     lowerName.contains('sana') || 
                     lowerName.contains('sadia') ||
                     lowerName.contains('maryam') ||
                     lowerName.contains('saba') ||
                     lowerName.contains('rabia') ||
                     lowerName.contains('nida') ||
                     lowerName.contains('asma') ||
                     lowerName.contains('kiran') ||
                     lowerName.contains('amna') ||
                     lowerName.contains('uzma') ||
                     lowerName.contains('farah') ||
                     lowerName.contains('sobia') ||
                     lowerName.contains('maria') ||
                     lowerName.contains('zoya') ||
                     lowerName.contains('mehak') ||
                     lowerName.contains('mehek') ||
                     lowerName.contains('hira') ||
                     lowerName.contains('sara') ||
                     lowerName.contains('seher') ||
                     lowerName.contains('komal') ||
                     lowerName.contains('sidra') ||
                     lowerName.contains('fiza') ||
                     lowerName.contains('iqra');
    
    final int hash = name.hashCode.abs();
    
    if (isFemale) {
      final urls = [
        "https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=400",
        "https://images.unsplash.com/photo-1560750588-73207b1ef5b8?w=400",
        "https://images.unsplash.com/photo-1522335789203-aabd1fc54bc9?w=400",
        "https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=400",
        "https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=400",
        "https://images.unsplash.com/photo-1524504388940-b1c1722653e1?w=400",
        "https://images.unsplash.com/photo-1517841905240-472988babdf9?w=400",
        "https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=400",
      ];
      return urls[hash % urls.length];
    } else {
      final urls = [
        "https://images.unsplash.com/photo-1472099645785-5658abf4ff4e?w=400",
        "https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400",
        "https://images.unsplash.com/photo-1506794778202-cad84cf45f1d?w=400",
        "https://images.unsplash.com/photo-1539571696357-5a69c17a67c6?w=400",
        "https://images.unsplash.com/photo-1621905251189-08b45d6a269e?w=400",
        "https://images.unsplash.com/photo-1504328345606-18bbc8c9d7d1?w=400",
        "https://images.unsplash.com/photo-1584622650111-993a426fbf0a?w=400",
        "https://images.unsplash.com/photo-1558403194-611308249627?w=400",
        "https://images.unsplash.com/photo-1521590832167-7bcbfaa6381f?w=400",
        "https://images.unsplash.com/photo-1500648767791-00dcc994a43e?w=400",
        "https://images.unsplash.com/photo-1492562080023-ab3db95bfbce?w=400",
        "https://images.unsplash.com/photo-1519085360753-af0119f7cbe7?w=400",
      ];
      return urls[hash % urls.length];
    }
  }

  final String name;
  final String? photoUrl;
  final double radius;

  const ProviderAvatar({
    super.key,
    required this.name,
    this.photoUrl,
    this.radius = 25,
  });

  @override
  Widget build(BuildContext context) {
    final String finalUrl = (photoUrl == null || 
                             photoUrl!.trim().isEmpty || 
                             photoUrl!.trim().toLowerCase() == 'null') 
        ? getFallbackPhoto(name) 
        : photoUrl!;


    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.accent.withValues(alpha: 0.1),
      child: ClipOval(
        child: Image.network(
          finalUrl,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _fallbackLetter(),
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Center(
              child: CircularProgressIndicator(
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                        loadingProgress.expectedTotalBytes!
                    : null,
                strokeWidth: 2,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _fallbackLetter() {
    return Text(
      name.isNotEmpty ? name[0].toUpperCase() : '?',
      style: TextStyle(
        color: AppColors.accent,
        fontWeight: FontWeight.bold,
        fontSize: radius * 0.8,
      ),
    );
  }
}