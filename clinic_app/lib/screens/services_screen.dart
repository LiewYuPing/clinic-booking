// Tab 1: the list of clinic services. Tap "Book" to choose a slot.

import 'package:flutter/material.dart';

import '../api.dart';
import '../format.dart';
import '../models.dart';
import '../widgets.dart';
import 'book_screen.dart';

class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  late Future<List<Service>> _services;

  @override
  void initState() {
    super.initState();
    _services = Api.getServices();
  }

  void _reload() {
    setState(() {
      _services = Api.getServices();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Clinic Services')),
      body: PageBody(
        child: FutureBuilder<List<Service>>(
          future: _services,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const LoadingView();
            }
            if (snapshot.hasError) {
              return ErrorView(message: '${snapshot.error}', onRetry: _reload);
            }
            final services = snapshot.data!;
            if (services.isEmpty) {
              return const EmptyView(
                icon: Icons.medical_services_outlined,
                message: 'No services are available right now.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: services.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) => ServiceCard(service: services[index]),
            );
          },
        ),
      ),
    );
  }
}

class ServiceCard extends StatelessWidget {
  const ServiceCard({super.key, required this.service});

  final Service service;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const CircleAvatar(child: Icon(Icons.local_hospital_outlined)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(service.name, style: textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text('${service.doctorName} · ${service.department}'),
                  Text(
                    '${service.durationMinutes} min · ${money(service.price)}',
                    style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (context) => BookScreen(service: service)),
              ),
              child: const Text('Book'),
            ),
          ],
        ),
      ),
    );
  }
}
