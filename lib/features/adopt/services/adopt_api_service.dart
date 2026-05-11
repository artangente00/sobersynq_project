// lib/features/adopt/services/adopt_api_service.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/animal.dart';

class AdoptApiService {
  // 🔧 DEVELOPER: Replace with your deployed Cloud Run URL
  static const String baseUrl = 'https://sobersynq-adopt-XXXX-uw.a.run.app';
  static const bool useMockData = true;

  // For local development:
  // static const String baseUrl = 'http://localhost:8080';

  static final AdoptApiService _instance = AdoptApiService._internal();
  factory AdoptApiService() => _instance;
  AdoptApiService._internal();

  final http.Client _client = http.Client();

  Future<List<Animal>> getAnimals({
    AnimalFilters? filters,
    int page = 1,
    int limit = 20,
  }) async {
    if (useMockData) {
      return _getMockAnimals(filters: filters, page: page, limit: limit);
    }

    final params = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
      ...?filters?.toQueryParams(),
    };

    final uri = Uri.parse('$baseUrl/animals').replace(queryParameters: params);

    try {
      final response = await _client
          .get(uri, headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final animals = (data['animals'] as List<dynamic>)
            .map((a) => Animal.fromJson(a as Map<String, dynamic>))
            .toList();
        return animals;
      } else {
        return _getMockAnimals(filters: filters, page: page, limit: limit);
      }
    } catch (e) {
      // Return mock data if backend is not reachable or returns an error.
      return _getMockAnimals(filters: filters, page: page, limit: limit);
    }
  }

  Future<Animal> getAnimal(String id) async {
    if (useMockData) {
      return _getMockAnimalById(id);
    }

    final uri = Uri.parse('$baseUrl/animals/$id');

    try {
      final response = await _client
          .get(uri, headers: {'Content-Type': 'application/json'})
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return Animal.fromJson(
          json.decode(response.body) as Map<String, dynamic>,
        );
      } else {
        return _getMockAnimalById(id);
      }
    } catch (e) {
      return _getMockAnimalById(id);
    }
  }

  List<Animal> _getMockAnimals({
    AnimalFilters? filters,
    int page = 1,
    int limit = 20,
  }) {
    Iterable<Animal> filtered = _mockAnimals;

    if (filters != null) {
      if (filters.species != null && filters.species!.isNotEmpty) {
        filtered = filtered.where(
          (a) => a.species.toLowerCase() == filters.species!.toLowerCase(),
        );
      }
      if (filters.sex != null && filters.sex!.isNotEmpty) {
        filtered = filtered.where(
          (a) => a.sex.toLowerCase() == filters.sex!.toLowerCase(),
        );
      }
      if (filters.age != null && filters.age!.isNotEmpty) {
        filtered = filtered.where(
          (a) => a.age.toLowerCase() == filters.age!.toLowerCase(),
        );
      }
      if (filters.size != null && filters.size!.isNotEmpty) {
        filtered = filtered.where(
          (a) => a.size.toLowerCase() == filters.size!.toLowerCase(),
        );
      }
      if (filters.breed != null && filters.breed!.isNotEmpty) {
        final breed = filters.breed!.toLowerCase();
        filtered = filtered.where((a) => a.breed.toLowerCase().contains(breed));
      }
      if (filters.name != null && filters.name!.trim().isNotEmpty) {
        final query = filters.name!.toLowerCase();
        filtered = filtered.where((a) => a.name.toLowerCase().contains(query));
      }
    }

    final list = filtered.toList();
    final start = ((page - 1) * limit).clamp(0, list.length);
    final end = (start + limit).clamp(0, list.length);
    return list.sublist(start, end);
  }

  Animal _getMockAnimalById(String id) {
    return _mockAnimals.firstWhere(
      (a) => a.id == id,
      orElse: () => _mockAnimals.first,
    );
  }

  // Mock data for demo / when backend is offline
  static final List<Animal> _mockAnimals = [
    Animal(
      id: 'demo-1',
      name: 'Bella',
      species: 'Dog',
      breed: 'Labrador Mix',
      sex: 'Female',
      age: 'Young',
      size: 'Large',
      description:
          'Bella is a sweet, energetic girl who loves everyone she meets. Great with kids and other dogs. She knows basic commands and is house trained.',
      photos: [
        'https://psanimalshelter.org/wp-content/uploads/2020/04/DOG_Nymeria_Button.jpg',
      ],
      attributes: ['Good with kids', 'Good with dogs', 'House trained'],
      status: 'adoptable',
      shelterUrl: 'https://psanimalshelter.org/adopt/',
      spayedNeutered: true,
      houseTrained: true,
      shotsCurrent: true,
    ),
    Animal(
      id: 'demo-2',
      name: 'Mango',
      species: 'Dog',
      breed: 'Chihuahua Mix',
      sex: 'Male',
      age: 'Adult',
      size: 'Small',
      description:
          'Mango is a little guy with a big heart. He loves lap time and sunny walks in the desert. Perfectly sized for apartment living.',
      photos: [
        'https://psanimalshelter.org/wp-content/uploads/2020/04/DOG_Nymeria_Banner-copy-3.jpg',
      ],
      attributes: ['Good with adults', 'Lap dog', 'Quiet'],
      status: 'adoptable',
      shelterUrl: 'https://psanimalshelter.org/adopt/',
      spayedNeutered: true,
      houseTrained: true,
      shotsCurrent: true,
    ),
    Animal(
      id: 'demo-3',
      name: 'Luna',
      species: 'Cat',
      breed: 'Domestic Shorthair',
      sex: 'Female',
      age: 'Adult',
      size: 'Medium',
      description:
          'Luna is an independent yet affectionate cat who enjoys quiet evenings. She is perfectly happy as an only pet and would thrive with a calm adult household.',
      photos: [
        'https://psanimalshelter.org/wp-content/uploads/2020/05/Cat-Poots-Button.jpg',
      ],
      attributes: ['Independent', 'Affectionate', 'Indoor only'],
      status: 'adoptable',
      shelterUrl: 'https://psanimalshelter.org/adopt/',
      spayedNeutered: true,
      houseTrained: true,
      shotsCurrent: true,
    ),
    Animal(
      id: 'demo-4',
      name: 'Rocky',
      species: 'Dog',
      breed: 'German Shepherd Mix',
      sex: 'Male',
      age: 'Young',
      size: 'Large',
      description:
          'Rocky is a loyal and intelligent dog ready to be your best adventure buddy. He\'s learning fast and eager to please. Would do best as the only dog.',
      photos: [
        'https://psanimalshelter.org/wp-content/uploads/2020/06/multi-pet-banner-website-mid-century.jpg',
      ],
      attributes: ['Intelligent', 'Loyal', 'Active'],
      status: 'adoptable',
      shelterUrl: 'https://psanimalshelter.org/adopt/',
      spayedNeutered: true,
      shotsCurrent: true,
    ),
    Animal(
      id: 'demo-5',
      name: 'Peaches',
      species: 'Cat',
      breed: 'Tabby Mix',
      sex: 'Female',
      age: 'Baby',
      size: 'Small',
      description:
          'Peaches is an irresistible kitten full of energy and curiosity. She loves to play and cuddle in equal measure. Looking for her forever family!',
      photos: [
        'https://psanimalshelter.org/wp-content/uploads/2020/05/cats-banner-copy.jpg',
      ],
      attributes: ['Playful', 'Curious', 'Social'],
      status: 'adoptable',
      shelterUrl: 'https://psanimalshelter.org/adopt/',
      spayedNeutered: false,
      shotsCurrent: true,
    ),
    Animal(
      id: 'demo-6',
      name: 'Duke',
      species: 'Dog',
      breed: 'Pit Bull Mix',
      sex: 'Male',
      age: 'Adult',
      size: 'Large',
      description:
          'Duke is a gentle giant who just wants a couch to call his own. Calm, sweet, and great on a leash. He has been at the shelter too long and deserves a loving home.',
      photos: [
        'https://psanimalshelter.org/wp-content/uploads/2020/05/GPigs-ClementineWinston-Button-1.jpg',
      ],
      attributes: ['Gentle', 'Calm', 'Leash trained'],
      status: 'adoptable',
      shelterUrl: 'https://psanimalshelter.org/adopt/',
      spayedNeutered: true,
      houseTrained: true,
      shotsCurrent: true,
    ),
  ];
}

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => 'ApiException: $message (HTTP $statusCode)';
}
