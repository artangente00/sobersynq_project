import 'dart:io';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/emergency_contact.dart';

class EmergencyContactsService {
  static const String _selectedContactsKey = 'selected_emergency_contacts';
  static const int _maxContacts = 5;

  // Request contact permissions
  Future<PermissionStatus> requestContactPermission() async {
    try {
      PermissionStatus status = PermissionStatus.denied;

      if (Platform.isIOS) {
        // FlutterContacts talks directly to the native contacts framework.
        // Requesting permission through it makes iOS register the permission
        // so it shows up in Settings for the app.
        final grantedByPlugin =
            await FlutterContacts.requestPermission(readonly: true);
        if (grantedByPlugin) {
          status = PermissionStatus.granted;
        } else {
          status = await Permission.contacts.request();
        }
      } else if (Platform.isAndroid) {
        status = await Permission.contacts.request();
      }

      // Treat restricted as a permanent denial so we can guide users to Settings.
      if (status == PermissionStatus.restricted) {
        status = PermissionStatus.permanentlyDenied;
      }

      print('Contact permission status after request: $status');
      return status;
    } catch (e) {
      print('Error requesting contact permission: $e');
      return PermissionStatus.denied;
    }
  }

  // Check if contact permission is granted
  Future<bool> hasContactPermission() async {
    try {
      if (Platform.isAndroid) {
        final status = await Permission.contacts.status;
        print('Android contact permission check: $status');
        return status == PermissionStatus.granted;
      } else if (Platform.isIOS) {
        final status = await Permission.contacts.status;
        print('iOS contact permission check: $status');
        return status == PermissionStatus.granted;
      }
      return false;
    } catch (e) {
      print('Error checking contact permission: $e');
      return false;
    }
  }

  // Get current permission status
  Future<PermissionStatus> getContactPermissionStatus() async {
    try {
      if (Platform.isAndroid) {
        final status = await Permission.contacts.status;
        print('Android contact permission status: $status');
        return status;
      } else if (Platform.isIOS) {
        final status = await Permission.contacts.status;
        print('iOS contact permission status: $status');
        if (status == PermissionStatus.restricted) {
          return PermissionStatus.permanentlyDenied;
        }
        return status;
      }
      return PermissionStatus.denied;
    } catch (e) {
      print('Error getting contact permission status: $e');
      return PermissionStatus.denied;
    }
  }

  // Get all contacts from device
  Future<List<Contact>> getAllContacts() async {
    try {
      var hasPermission = await hasContactPermission();
      // On iOS, explicitly request via the contacts plugin to ensure the
      // system registers the permission and exposes it in Settings.
      if (!hasPermission && Platform.isIOS) {
        hasPermission = await FlutterContacts.requestPermission(readonly: true);
      }

      if (!hasPermission) {
        print('Contact permission not granted');
        throw Exception('Contact permission not granted');
      }

      print('Requesting contacts from device...');
      final contacts = await FlutterContacts.getContacts(withProperties: true);
      print('Retrieved ${contacts.length} contacts from device');
      
      // Filter contacts that have phone numbers
      final contactsWithPhones = contacts.where((contact) => 
        contact.phones.isNotEmpty
      ).toList();
      
      print('Found ${contactsWithPhones.length} contacts with phone numbers');
      return contactsWithPhones;
    } catch (e) {
      print('Error getting contacts: $e');
      if (e.toString().contains('permission')) {
        throw Exception('Contact access denied. Please grant permission in Settings.');
      }
      throw Exception('Failed to load contacts: ${e.toString()}');
    }
  }

  // Convert device contact to emergency contact
  EmergencyContact _convertToEmergencyContact(Contact contact) {
    final phoneNumber = contact.phones.isNotEmpty 
        ? contact.phones.first.number
        : '';
    final email = contact.emails.isNotEmpty
        ? contact.emails.first.address
        : '';

    return EmergencyContact(
      id: contact.id,
      name: contact.displayName.isNotEmpty ? contact.displayName : 'Unknown',
      phoneNumber: phoneNumber,
      email: email,
      fcmToken: '',
    );
  }

  // Get contacts for selection (with existing selections)
  Future<List<EmergencyContact>> getContactsForSelection() async {
    try {
      final deviceContacts = await getAllContacts();
      final selectedContacts = await getSelectedContacts();
      
      // Convert device contacts to emergency contacts
      final emergencyContacts = deviceContacts.map((contact) {
        final emergencyContact = _convertToEmergencyContact(contact);

        // If this device contact is already selected, carry over saved metadata.
        EmergencyContact? selectedMatch;
        for (final selected in selectedContacts) {
          if (selected.phoneNumber == emergencyContact.phoneNumber) {
            selectedMatch = selected;
            break;
          }
        }

        if (selectedMatch != null) {
          return emergencyContact.copyWith(
            isSelected: true,
            customLabel: selectedMatch.customLabel,
            email: selectedMatch.email.isNotEmpty
                ? selectedMatch.email
                : emergencyContact.email,
            fcmToken: selectedMatch.fcmToken,
          );
        }

        return emergencyContact;
      }).toList();

      return emergencyContacts;
    } catch (e) {
      print('Error getting contacts for selection: $e');
      return [];
    }
  }

  // Save selected emergency contacts
  Future<bool> saveSelectedContacts(List<EmergencyContact> contacts) async {
    try {
      if (contacts.length > _maxContacts) {
        throw Exception('Cannot select more than $_maxContacts contacts');
      }

      final prefs = await SharedPreferences.getInstance();
      final contactsJson = contacts.map((contact) => contact.toJson()).toList();
      final jsonString = json.encode(contactsJson);
      
      return await prefs.setString(_selectedContactsKey, jsonString);
    } catch (e) {
      print('Error saving selected contacts: $e');
      return false;
    }
  }

  // Get selected emergency contacts
  Future<List<EmergencyContact>> getSelectedContacts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonString = prefs.getString(_selectedContactsKey);
      
      if (jsonString == null) {
        return [];
      }

      final List<dynamic> contactsJson = json.decode(jsonString);
      return contactsJson.map((json) => EmergencyContact.fromJson(json)).toList();
    } catch (e) {
      print('Error getting selected contacts: $e');
      return [];
    }
  }

  // Remove a contact from selected contacts
  Future<bool> removeContact(String contactId) async {
    try {
      final selectedContacts = await getSelectedContacts();
      final updatedContacts = selectedContacts.where((contact) => 
        contact.id != contactId
      ).toList();
      
      return await saveSelectedContacts(updatedContacts);
    } catch (e) {
      print('Error removing contact: $e');
      return false;
    }
  }

  // Clear all selected contacts
  Future<bool> clearAllContacts() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.remove(_selectedContactsKey);
    } catch (e) {
      print('Error clearing contacts: $e');
      return false;
    }
  }

  // Get contact by phone number
  Future<EmergencyContact?> getContactByPhoneNumber(String phoneNumber) async {
    try {
      final selectedContacts = await getSelectedContacts();
      return selectedContacts.firstWhere(
        (contact) => contact.phoneNumber == phoneNumber,
        orElse: () => EmergencyContact(id: '', name: '', phoneNumber: ''),
      );
    } catch (e) {
      return null;
    }
  }

  // Check if maximum contacts limit reached
  bool canAddMoreContacts(List<EmergencyContact> currentContacts) {
    return currentContacts.length < _maxContacts;
  }

  // Get maximum contacts limit
  int get maxContacts => _maxContacts;
}
