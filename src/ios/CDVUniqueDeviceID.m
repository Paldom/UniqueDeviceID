//
//  CDVUniqueDeviceID.m
//

#import "CDVUniqueDeviceID.h"
#import <Security/Security.h>

static NSString *const kBackupKey = @"UniqueDeviceID.uuid";
static NSString *const kLegacyKey = @"uuid"; // written by 1.x

@implementation CDVUniqueDeviceID

- (void)get:(CDVInvokedUrlCommand *)command
{
    [self.commandDelegate runInBackground:^{
        OSStatus status = errSecSuccess;
        NSString *uuid = [self uuidWithStatus:&status];
        CDVPluginResult *result = uuid
            ? [CDVPluginResult resultWithStatus:CDVCommandStatus_OK messageAsString:uuid]
            : [CDVPluginResult resultWithStatus:CDVCommandStatus_ERROR
                                messageAsString:[NSString stringWithFormat:@"Keychain error %d", (int)status]];
        [self.commandDelegate sendPluginResult:result callbackId:command.callbackId];
    }];
}

- (NSString *)uuidWithStatus:(OSStatus *)status
{
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    // Same attributes as 1.x, so existing IDs are found and other items of the app are left alone.
    NSDictionary *item = @{
        (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
        (__bridge id)kSecAttrService: [[NSBundle mainBundle] bundleIdentifier],
        (__bridge id)kSecAttrAccount: @"uuid",
        (__bridge id)kSecAttrGeneric: [@"uuid" dataUsingEncoding:NSUTF8StringEncoding]
    };

    // Concurrent first calls must not each create an ID.
    @synchronized ([CDVUniqueDeviceID class]) {
        NSMutableDictionary *query = [item mutableCopy];
        query[(__bridge id)kSecReturnData] = @YES;
        CFTypeRef data = NULL;
        NSString *uuid = nil;
        *status = SecItemCopyMatching((__bridge CFDictionaryRef)query, &data);

        if (*status == errSecSuccess) {
            uuid = [[NSString alloc] initWithData:(__bridge_transfer NSData *)data encoding:NSUTF8StringEncoding];
        } else if (*status != errSecItemNotFound) {
            return nil; // For example, locked since reboot. A new ID here would replace the real one.
        }

        if (uuid.length == 0) {
            // An iCloud restore to a new device brings back NSUserDefaults but not the Keychain.
            // The app may use the 1.x key for something else, so only accept a UUID from it.
            NSString *legacy = [defaults stringForKey:kLegacyKey] ?: @"";
            uuid = [defaults stringForKey:kBackupKey]
                ?: [[[NSUUID alloc] initWithUUIDString:legacy] UUIDString]
                ?: [[NSUUID UUID] UUIDString];
            NSDictionary *value = @{(__bridge id)kSecValueData: [uuid dataUsingEncoding:NSUTF8StringEncoding]};
            if (*status == errSecSuccess) { // 1.x could store an empty string
                *status = SecItemUpdate((__bridge CFDictionaryRef)item, (__bridge CFDictionaryRef)value);
            } else {
                NSMutableDictionary *attributes = [item mutableCopy];
                [attributes addEntriesFromDictionary:value];
                attributes[(__bridge id)kSecAttrAccessible] = (__bridge id)kSecAttrAccessibleAfterFirstUnlock;
                *status = SecItemAdd((__bridge CFDictionaryRef)attributes, NULL);
            }
            if (*status != errSecSuccess) {
                return nil;
            }
        }

        [defaults setObject:uuid forKey:kBackupKey];
        return uuid;
    }
}

@end
