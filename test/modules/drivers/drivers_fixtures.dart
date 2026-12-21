import 'package:vanep_mobile/modules/drivers/data/dtos/driver_dto.dart';
import 'package:vanep_mobile/modules/drivers/data/dtos/driver_profile_dto.dart';

const testDriverDto = DriverDto(
  token: 'driver-1',
  name: 'Carlos Souza',
  rating: 4.8,
  experienceYears: 8,
  city: 'Taguatinga',
);

const testDriverDtoNoRating = DriverDto(
  token: 'driver-2',
  name: 'Ana Pereira',
  experienceYears: 5,
  city: 'Ceilândia',
);

const testRecentDrivers = [testDriverDto, testDriverDtoNoRating];

Map<String, dynamic> driversPageJson(List<Map<String, dynamic>> content) => {
  'content': content,
  'totalElements': content.length,
  'size': content.length,
  'number': 0,
};

const carlosJson = {
  'token': 'driver-1',
  'name': 'Carlos Souza',
  'photo': 'https://cdn.vanep.com/carlos.jpg',
  'rating': 4.8,
  'experienceYears': 8,
  'city': 'Taguatinga',
};

const carlosProfileJson = {
  'token': 'driver-1',
  'name': 'Carlos Souza',
  'phone': '61999990000',
  'photo': '/api/drivers/driver-1/photo',
  'rating': 4.8,
  'bio': 'Levo criança há 8 anos.',
  'experienceYears': 8,
  'available': true,
  'verified': true,
  'ratingCount': 2,
  'workStartTime': '06:00:00',
  'workEndTime': '19:00:00',
  'workDays': [
    'MONDAY',
    'TUESDAY',
    'WEDNESDAY',
    'THURSDAY',
    'FRIDAY',
    'HOLIDAY',
  ],
  'waitToleranceMinutes': 5,
  'ratingBreakdown': [
    {'stars': 5, 'count': 1},
    {'stars': 4, 'count': 1},
    {'stars': 3, 'count': 0},
    {'stars': 2, 'count': 0},
    {'stars': 1, 'count': 0},
  ],
  'ratings': [
    {
      'authorName': 'Rodrigo M.',
      'rating': 4.0,
      'comment': null,
      'createdAt': '2026-03-12T15:00:00Z',
    },
    {
      'authorName': 'Patrícia S.',
      'rating': 5,
      'comment': 'Muito pontual.',
      'createdAt': '2026-02-01T10:30:00.123456Z',
    },
  ],
  'serviceAreas': ['Taguatinga', 'Ceilândia', 'Águas Claras'],
  'vehicles': [
    {
      'token': 'van-1',
      'brand': 'Mercedes-Benz',
      'model': 'Sprinter',
      'manufactureYear': 2021,
      'color': 'Branca',
      'capacity': 15,
      'photoFront': '/api/vehicles/van-1/photo-front',
    },
  ],
};

const testDriverProfile = DriverProfileDto(
  token: 'driver-1',
  name: 'Carlos Souza',
  phone: '61999990000',
  rating: 4.8,
  bio: 'Levo criança há 8 anos.',
  experienceYears: 8,
  verified: true,
  serviceAreas: ['Taguatinga', 'Ceilândia', 'Águas Claras'],
  vehicles: [
    DriverProfileVehicleDto(
      token: 'van-1',
      brand: 'Mercedes-Benz',
      model: 'Sprinter',
      manufactureYear: 2021,
      color: 'Branca',
      capacity: 15,
    ),
  ],
);

const testDriverProfileWithoutVan = DriverProfileDto(
  token: 'driver-2',
  name: 'Ana Pereira',
);

// Own photo URLs: the CI runs every test in one isolate, sharing the image cache.
const testDriverProfileWithPhotos = DriverProfileDto(
  token: 'driver-photos',
  name: 'Carlos Souza',
  photoUrl: '/api/drivers/driver-photos/photo',
  vehicles: [
    DriverProfileVehicleDto(
      token: 'van-photos',
      brand: 'Mercedes-Benz',
      model: 'Sprinter',
      manufactureYear: 2021,
      color: 'Branca',
      capacity: 15,
      photoFrontUrl: '/api/vehicles/van-photos/photo-front',
      photoSideUrl: '/api/vehicles/van-photos/photo-side',
    ),
  ],
);

Map<String, dynamic> ratingsPageJson(
  List<Map<String, Object?>> content, {
  required bool last,
}) => {'content': content, 'last': last, 'totalElements': content.length};

Map<String, Object?> ratingJson(String authorName, {String? comment}) => {
  'authorName': authorName,
  'rating': 5.0,
  'comment': comment,
  'createdAt': '2026-03-12T15:00:00Z',
};

DriverProfileRatingDto ratingOf(String authorName, {String? comment}) =>
    DriverProfileRatingDto.fromJson(ratingJson(authorName, comment: comment));
