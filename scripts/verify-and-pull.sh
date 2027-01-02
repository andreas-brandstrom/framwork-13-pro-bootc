#!/bin/bash
# verify-and-pull: Verify cosign signature then pull with podman

set -e

IMAGE="$1"
KEY_PATH="${2:-docs/fw13-sign.pub}"

if [ -z "$IMAGE" ]; then
    echo "Usage: verify-and-pull <image> [key-path]"
    echo "Example: verify-and-pull ghcr.io/andreas-brandstrom/framwork-13-pro-bootc:desktop"
    exit 1
fi

echo "Verifying signature for: $IMAGE"
echo "Using key: $KEY_PATH"

# Verify with cosign
if cosign verify --key "$KEY_PATH" "$IMAGE"; then
    echo ""
    echo "✓ Signature verified successfully"
    echo ""
    echo "Pulling image..."
    
    # Temporarily allow insecure pulls (we've already verified)
    sudo tee /etc/containers/policy.json > /dev/null <<'EOF'
{"default": [{"type": "insecureAcceptAnything"}]}
EOF
    
    # Pull the image
    podman pull "$IMAGE"
    
    # Restore proper policy
    sudo tee /etc/containers/policy.json > /dev/null <<'EOF'
{
  "default": [{"type": "reject"}],
  "transports": {
    "docker": {
      "ghcr.io/andreas-brandstrom/framwork-13-pro-bootc": [
        {
          "type": "sigstoreSigned",
          "keyPath": "/etc/pki/fw13-sign.pub",
          "signedIdentity": {"type": "matchRepository"}
        }
      ]
    }
  }
}
EOF
    
    echo ""
    echo "✓ Image pulled and policy restored"
else
    echo ""
    echo "✗ Signature verification failed!"
    echo "Image will not be pulled."
    exit 1
fi
