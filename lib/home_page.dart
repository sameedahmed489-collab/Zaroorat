import 'package:flutter/material.dart';
import 'dart:ui';
import 'app_colors.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          const _HomeAppBar(),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  const _SearchBar(),
                  const SizedBox(height: 32),
                  const _SectionHeader(title: 'Active Bookings', actionText: 'View all'),
                  const SizedBox(height: 16),
                  const _ActiveBookingsList(),
                  const SizedBox(height: 32),
                  const _SectionHeader(title: 'AI Recommendations'),
                  const SizedBox(height: 16),
                  const _AIRecommendationsGrid(),
                  const SizedBox(height: 32),
                  const _SectionHeader(title: 'Popular Services'),
                  const SizedBox(height: 16),
                  const _PopularServicesGrid(),
                  const SizedBox(height: 120), // Padding for BottomNavBar
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeAppBar extends StatelessWidget {
  const _HomeAppBar();

  @override
  Widget build(BuildContext context) {
    return SliverAppBar(
      pinned: true,
      floating: true,
      backgroundColor: AppColors.surface.withValues(alpha: 0.8),
      flexibleSpace: ClipRRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(color: Colors.transparent),
        ),
      ),
      title: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.surfaceBright,
            backgroundImage: const NetworkImage(
              'https://lh3.googleusercontent.com/aida-public/AB6AXuAcgxNKKJ-wJE1zdQigQjCR4X8UCCM00UEozWEBeAgxHy2gzgDx0_5TPptpM2EIMnlEBHV3HWfeVprb1v2oIazRF_DzfqFZ2HjsrFwIT4K2ZpCEBO-PYpdTRNJw5O0ltPMGRpe9aweo0e2lV2axBF7S839uuPQoSJPxTNIxhvto1z_AgVU2WhFA3-vU38fz8wrTpf8eTiJCekv4cFVZSdoXF2ccFpTjvd9ZW6Ms-HaFa956uR9H9VqdSBewnPWWm7fVsuEiwDSqcds'
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Assalam-o-Alaikum,',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const Text(
                'AI Service Hub',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.secondaryLime,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        Container(
          margin: const EdgeInsets.only(right: 8),
          decoration: BoxDecoration(
            color: AppColors.glassBackground,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: IconButton(
            icon: const Icon(Icons.notifications_none_rounded, color: AppColors.secondaryLime),
            onPressed: () {},
          ),
        ),
        Container(
          margin: const EdgeInsets.only(right: 20),
          alignment: Alignment.center,
          child: const Text(
            'UR',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.secondaryLime,
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.glassBackground,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: AppColors.glassBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 32,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 16),
          const Icon(Icons.search, color: AppColors.primaryTealLight),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'آپ کو کس چیز کی ضرورت ہے؟',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                Text(
                  'Search services or ask AI...',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurface.withValues(alpha: 0.4),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.secondaryLime,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.secondaryLime.withValues(alpha: 0.25),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Icon(Icons.mic, color: Colors.black),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? actionText;

  const _SectionHeader({required this.title, this.actionText});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.onSurface,
          ),
        ),
        if (actionText != null)
          Row(
            children: [
              Text(
                actionText!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.secondaryLime,
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.arrow_forward_rounded, size: 16, color: AppColors.secondaryLime),
            ],
          ),
      ],
    );
  }
}

class _ActiveBookingsList extends StatelessWidget {
  const _ActiveBookingsList();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          _BookingCard(
            title: 'Electrician',
            subtitle: 'Arriving in 15 mins',
            icon: Icons.electric_bolt,
            statusText: 'Live',
            isLive: true,
            providerName: 'Ali Ahmed is on the way',
            providerImage: 'https://lh3.googleusercontent.com/aida-public/AB6AXuC9GZafa42lXD2ScS1xykQlKCQaVaC7OJPNGVmIX9HcJKRp0VyGNfAjUmdicnWs-WVRaz-koQUolSsiqc-n7TGHqamtJZ3x877sRgWSBdVNVyw-sc2QoCemuxOO1MiHV75FwYwD9pdLX7IaegAPOEz_jS0jSmAJXqRIW63au4_rcEHb-T1jDcZDPaYlAvFKIhJN0LQFUv5JJeInEd8cuQfbgb6B3fN_Nk70RcMYC4dN_6q6blMdrqbZXfrXOIqdzZ_TKHzwUwQmJOg',
          ),
          const SizedBox(width: 16),
          const _BookingCard(
            title: 'AC Repair',
            subtitle: 'Scheduled: Tomorrow',
            icon: Icons.ac_unit,
            statusText: '',
            isLive: false,
            providerName: 'June 12, 10:00 AM',
          ),
        ],
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String statusText;
  final bool isLive;
  final String providerName;
  final String? providerImage;

  const _BookingCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.statusText,
    required this.isLive,
    required this.providerName,
    this.providerImage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.glassBackground,
        borderRadius: BorderRadius.circular(16),
        border: isLive
          ? const Border(
              left: BorderSide(color: AppColors.secondaryLime, width: 4),
              right: BorderSide(color: AppColors.glassBorder),
              top: BorderSide(color: AppColors.glassBorder),
              bottom: BorderSide(color: AppColors.glassBorder),
            )
          : Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.surfaceBright,
                    child: Icon(icon, color: isLive ? AppColors.secondaryLime : AppColors.onSurfaceVariant),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
              if (isLive)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryLime.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    statusText.toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.secondaryLime,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (providerImage != null) ...[
                CircleAvatar(
                  radius: 12,
                  backgroundImage: NetworkImage(providerImage!),
                ),
                const SizedBox(width: 8),
              ] else ...[
                Icon(Icons.schedule, size: 16, color: AppColors.onSurfaceVariant),
                const SizedBox(width: 8),
              ],
              Text(
                providerName,
                style: TextStyle(color: AppColors.onSurface.withValues(alpha: 0.8), fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AIRecommendationsGrid extends StatelessWidget {
  const _AIRecommendationsGrid();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _FeaturedRecommendation(),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _SmallRecommendation(
                title: 'Pipe Inspection',
                subtitle: 'Pre-monsoon special',
                price: 'Rs. 1,200',
                icon: Icons.plumbing,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _SmallRecommendation(
                title: 'Wall Painting',
                subtitle: 'Top rated providers',
                price: 'From Rs. 5,000',
                icon: Icons.format_paint,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FeaturedRecommendation extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        image: const DecorationImage(
          image: NetworkImage('https://lh3.googleusercontent.com/aida-public/AB6AXuBvt1W87Ktt8ujzqf5MbcU1ga82ThOZFYmnsZeMAbpT7lo0NcQdoXPQ-NjdPIWS2xlbXr941-2Iuyflic7sdkLOJz4OHzg4rj0FHDDAxQTrK6FOHyNQxL_a-8ZfnhauMvFMXNYKZMpLPYDycoeLsJd7zG8vRXBhMrImUDpuuqo3I2bIOBTKfap6C_UdNGv5bUavJm-DRcqdjE7ymk97qH9MxD6rhXggQdNayDdpcUT3sQbxZ3c3UTfqbzA_6Dz5fVzVsxBZYDu479A'),
          fit: BoxFit.cover,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              AppColors.background,
              AppColors.background.withValues(alpha: 0.3),
              Colors.transparent,
            ],
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.secondaryLime,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'SMART PICK',
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    '4.9 ★',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Premium Home Deep Cleaning',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'AI-optimized schedule for your area.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondaryLime,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                elevation: 8,
                shadowColor: AppColors.secondaryLime.withValues(alpha: 0.5),
              ),
              child: const Text('Book Now', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallRecommendation extends StatelessWidget {
  final String title;
  final String subtitle;
  final String price;
  final IconData icon;

  const _SmallRecommendation({
    required this.title,
    required this.subtitle,
    required this.price,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.glassBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.secondaryLime.withValues(alpha: 0.1),
            child: Icon(icon, color: AppColors.secondaryLime),
          ),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const SizedBox(height: 4),
          Text(subtitle, style: TextStyle(color: AppColors.onSurfaceVariant, fontSize: 12)),
          const SizedBox(height: 8),
          Text(price, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.secondaryLime)),
        ],
      ),
    );
  }
}

class _PopularServicesGrid extends StatelessWidget {
  const _PopularServicesGrid();

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 0.8,
      children: [
        _ServiceItem(icon: Icons.ac_unit, label: 'AC Service'),
        _ServiceItem(icon: Icons.construction, label: 'Plumbing'),
        _ServiceItem(icon: Icons.flash_on, label: 'Electrician'),
        _ServiceItem(icon: Icons.cleaning_services, label: 'Cleaning'),
        _ServiceItem(icon: Icons.pest_control, label: 'Pest Control'),
        _ServiceItem(icon: Icons.grid_view, label: 'More'),
      ],
    );
  }
}

class _ServiceItem extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ServiceItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.glassBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: Icon(icon, size: 32, color: AppColors.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
