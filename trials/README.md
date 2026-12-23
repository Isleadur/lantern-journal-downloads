# Trials

Lantern apps to try on Windows, offered in Lamppost under "Trials". They stand next to the present apps and replace nothing.
To refresh one, put the new file here under the same name, make its fingerprint again, and push both together:

    echo "sha512: $(openssl dgst -sha512 -binary Lantern-Study-Rust-Trial.exe | base64 -w0)" > Lantern-Study-Rust-Trial.yml

Lamppost refuses a file that does not match, and offers Update when the fingerprint is another one. The site passes them on through `functions/download/[file].js` (`TRIALS`).
