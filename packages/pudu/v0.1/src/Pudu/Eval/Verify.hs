{-| @Eval.Verify — checking a signature made with someone else's private key

    An identity provider signs the tokens it issues with a private key nobody
    else has, and publishes the public half. Checking a token means checking
    that signature. It cannot be done with a keyed digest, which needs both
    sides to hold the same secret: the whole arrangement exists so that a
    service can verify without being able to forge.

    Only verification is here. Signing needs a private key, and a service that
    verifies tokens from a provider has no reason to hold one; leaving it out
    means there is nothing to leak and nothing to misuse.

    Keys arrive as numbers rather than as a file format, because that is how a
    provider publishes them: a JWKS gives an RSA modulus and exponent, or a
    curve point's two coordinates, each as base64url. Parsing that belongs in
    the library, where a reader can see it. -}
module Pudu.Eval.Verify
  ( verifyRsaSha256
  , verifyEcdsaP256Sha256
  , x25519PublicKey
  , x25519SharedSecret
  , ed25519PublicKey
  , ed25519Sign
  , ed25519Verify
  ) where

import qualified Crypto.Error as CryptoError
import qualified Crypto.Hash.Algorithms as Algorithms
import qualified Crypto.Number.Serialize as Number
import qualified Crypto.PubKey.Curve25519 as Curve25519
import qualified Crypto.PubKey.ECC.ECDSA as Ecdsa
import qualified Crypto.PubKey.ECC.Types as Curve
import qualified Crypto.PubKey.Ed25519 as Ed25519
import qualified Crypto.PubKey.RSA as Rsa
import qualified Crypto.PubKey.RSA.PKCS15 as Pkcs15
import Data.Bits ((.&.))
import qualified Data.ByteArray as ByteArray
import qualified Data.ByteString as ByteString
import Data.Word (Word8)

{-| Whether an RSASSA-PKCS1-v1_5 signature over SHA-256 is genuine.

    This is `RS256`, which is what every identity provider a service is likely
    to meet actually issues. The modulus and exponent are the two numbers a
    provider publishes, in the big-endian form its JWKS carries them in.

    A malformed key answers `False` rather than raising: a key comes from
    outside, and a service checking a token should refuse it, not stop. -}
verifyRsaSha256
  :: ByteString.ByteString
  -> ByteString.ByteString
  -> ByteString.ByteString
  -> ByteString.ByteString
  -> Bool
verifyRsaSha256 modulus pubExp message signature
  | ByteString.null modulus || ByteString.null pubExp = False
  | otherwise =
      let n = Number.os2ip modulus
          e = Number.os2ip pubExp
          key = Rsa.PublicKey{Rsa.public_size = ByteString.length modulus, Rsa.public_n = n, Rsa.public_e = e}
       in n > 0 && e > 0 && Pkcs15.verify (Just Algorithms.SHA256) key message signature

{-| Whether an ECDSA signature over SHA-256 on the P-256 curve is genuine.

    This is `ES256`. The signature is the fixed sixty-four byte form a JWT
    carries — the two halves written out to the curve's size — rather than the
    variable-length DER an X.509 certificate carries, because those are not
    interchangeable and a token uses the first.

    A signature of any other length is refused. Reading a shorter one by
    padding it would accept signatures that are not the one that was made. -}
verifyEcdsaP256Sha256
  :: ByteString.ByteString
  -> ByteString.ByteString
  -> ByteString.ByteString
  -> ByteString.ByteString
  -> Bool
verifyEcdsaP256Sha256 x y message signature
  | ByteString.length signature /= 64 = False
  | ByteString.null x || ByteString.null y = False
  | otherwise =
      let (rBytes, sBytes) = ByteString.splitAt 32 signature
          point = Curve.Point (Number.os2ip x) (Number.os2ip y)
          key = Ecdsa.PublicKey (Curve.getCurveByName Curve.SEC_p256r1) point
          made = Ecdsa.Signature (Number.os2ip rBytes) (Number.os2ip sBytes)
       in Ecdsa.verify Algorithms.SHA256 key made message

{-| RFC 7748 X25519 public key from a 32-byte secret key (empty on wrong length). -}
x25519PublicKey :: ByteString.ByteString -> ByteString.ByteString
x25519PublicKey secret
  | ByteString.length secret /= 32 = ByteString.empty
  | otherwise = case Curve25519.secretKey secret of
      CryptoError.CryptoPassed sk -> ByteArray.convert (Curve25519.toPublic sk)
      CryptoError.CryptoFailed _ -> ByteString.empty

{-| RFC 7748 X25519 shared secret; rejects all-zero outputs from small-order peer keys. -}
x25519SharedSecret :: ByteString.ByteString -> ByteString.ByteString -> ByteString.ByteString
x25519SharedSecret secret peer
  | ByteString.length secret /= 32 || ByteString.length peer /= 32 = ByteString.empty
  | otherwise = case (Curve25519.secretKey secret, Curve25519.publicKey peer) of
      (CryptoError.CryptoPassed sk, CryptoError.CryptoPassed pk) ->
        let shared = ByteArray.convert (Curve25519.dh pk sk)
         in if ByteString.all (== 0) shared then ByteString.empty else shared
      _ -> ByteString.empty

{-| RFC 8032 Ed25519 public key from a 32-byte seed. -}
ed25519PublicKey :: ByteString.ByteString -> ByteString.ByteString
ed25519PublicKey seed
  | ByteString.length seed /= 32 = ByteString.empty
  | otherwise = case Ed25519.secretKey seed of
      CryptoError.CryptoPassed sk -> ByteArray.convert (Ed25519.toPublic sk)
      CryptoError.CryptoFailed _ -> ByteString.empty

{-| RFC 8032 Ed25519 deterministic signature (64 bytes). -}
ed25519Sign :: ByteString.ByteString -> ByteString.ByteString -> ByteString.ByteString
ed25519Sign seed message
  | ByteString.length seed /= 32 = ByteString.empty
  | otherwise = case Ed25519.secretKey seed of
      CryptoError.CryptoPassed sk ->
        ByteArray.convert (Ed25519.sign sk (Ed25519.toPublic sk) message)
      CryptoError.CryptoFailed _ -> ByteString.empty

{-| RFC 8032 Ed25519 verification with strict canonical S < L, canonical y < p, and small-order key rejection. -}
ed25519Verify :: ByteString.ByteString -> ByteString.ByteString -> ByteString.ByteString -> Bool
ed25519Verify pub message sig
  | ByteString.length pub /= 32 || ByteString.length sig /= 64 = False
  | not (canonicalY pub) || not (canonicalY (ByteString.take 32 sig)) = False
  | not (scalarBelowL (ByteString.drop 32 sig)) = False
  | isSmallOrderEd25519 pub = False
  | otherwise = case (Ed25519.publicKey pub, Ed25519.signature sig) of
      (CryptoError.CryptoPassed pk, CryptoError.CryptoPassed s) -> Ed25519.verify pk message s
      _ -> False

canonicalY :: ByteString.ByteString -> Bool
canonicalY bs =
  let top = ByteString.index bs 31 .&. 0x7f
   in top /= 0x7f
        || any (\i -> ByteString.index bs i /= 0xff) [1 .. 30]
        || ByteString.index bs 0 < 0xed

ed25519OrderL :: [Word8]
ed25519OrderL =
  [ 0xed, 0xd3, 0xf5, 0x5c, 0x1a, 0x63, 0x12, 0x58
  , 0xd6, 0x9c, 0xf7, 0xa2, 0xde, 0xf9, 0xde, 0x14
  , 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0x10
  ]

scalarBelowL :: ByteString.ByteString -> Bool
scalarBelowL s = go 31
 where
  go i
    | i < 0 = False
    | ByteString.index s i < ed25519OrderL !! i = True
    | ByteString.index s i > ed25519OrderL !! i = False
    | otherwise = go (i - 1)

isSmallOrderEd25519 :: ByteString.ByteString -> Bool
isSmallOrderEd25519 pub = pub `elem` smallOrderPoints
 where
  smallOrderPoints =
    map ByteString.pack
      [ 0x01 : replicate 31 0x00
      , 0xec : replicate 30 0xff <> [0x7f]
      , replicate 32 0x00
      , replicate 31 0x00 <> [0x80]
      , [0x26,0xe8,0x95,0x8f,0xc2,0xb2,0x27,0xb0,0x45,0xc3,0xf4,0x89,0xf2,0xef,0x98,0xf0,0xd5,0xdf,0xac,0x05,0xd3,0xc6,0x33,0x39,0xb1,0x38,0x02,0x88,0x6d,0x53,0xfc,0x05]
      , [0x26,0xe8,0x95,0x8f,0xc2,0xb2,0x27,0xb0,0x45,0xc3,0xf4,0x89,0xf2,0xef,0x98,0xf0,0xd5,0xdf,0xac,0x05,0xd3,0xc6,0x33,0x39,0xb1,0x38,0x02,0x88,0x6d,0x53,0xfc,0x85]
      , [0xc7,0x17,0x6a,0x70,0x3d,0x4d,0xd8,0x4f,0xba,0x3c,0x0b,0x76,0x0d,0x10,0x67,0x0f,0x2a,0x20,0x53,0xfa,0x2c,0x39,0xcc,0xc6,0x4e,0xc7,0xfd,0x77,0x92,0xac,0x03,0x7a]
      , [0xc7,0x17,0x6a,0x70,0x3d,0x4d,0xd8,0x4f,0xba,0x3c,0x0b,0x76,0x0d,0x10,0x67,0x0f,0x2a,0x20,0x53,0xfa,0x2c,0x39,0xcc,0xc6,0x4e,0xc7,0xfd,0x77,0x92,0xac,0x03,0xfa]
      ]
