# iOS builds

On pushes to main, Actions archives the Xcode project and publishes a prerelease after validating the IPA. The default build is unsigned for manual signing.

For a signed build, configure the repository Actions secrets IOS_CERTIFICATE_BASE64 (base64 PKCS#12 with private key), IOS_CERTIFICATE_PASSWORD and IOS_PROVISIONING_PROFILE_BASE64 (base64 development or ad hoc profile for com.soldiersvszombies.game). Use a profile that includes the test device and matches the certificate. Re-run the workflow on main. Signed exports must pass codesign verification before publication.
