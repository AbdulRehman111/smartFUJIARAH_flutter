using System;
using Newtonsoft.Json;

namespace CleaningAPI.Models
{
    public sealed class ClientInitRequest
    {
        [JsonProperty("platform")]
        public string Platform { get; set; }

        [JsonProperty("purpose")]
        public string Purpose { get; set; }
    }

    public sealed class ClientInitResponse
    {
        [JsonProperty("success")]
        public bool Success { get; set; }

        [JsonProperty("challengeId")]
        public Guid ChallengeId { get; set; }

        [JsonProperty("challenge")]
        public string Challenge { get; set; }

        [JsonProperty("clientData")]
        public string ClientData { get; set; }

        [JsonProperty("powDifficulty")]
        public int PowDifficulty { get; set; }

        [JsonProperty("expiresInSeconds")]
        public int ExpiresInSeconds { get; set; }
    }

    public sealed class ClientRegistrationRequest
    {
        [JsonProperty("challengeId")]
        public Guid ChallengeId { get; set; }

        [JsonProperty("powNonce")]
        public string PowNonce { get; set; }

        [JsonProperty("clientData")]
        public string ClientData { get; set; }

        [JsonProperty("keyId")]
        public string KeyId { get; set; }

        [JsonProperty("attestationObject")]
        public string AttestationObject { get; set; }
    }

    public sealed class TokenRequestNew
    {
        [JsonProperty("challengeId")]
        public Guid ChallengeId { get; set; }

        [JsonProperty("platform")]
        public string Platform { get; set; }

        [JsonProperty("clientData")]
        public string ClientData { get; set; }

        [JsonProperty("powNonce")]
        public string PowNonce { get; set; }

        [JsonProperty("username")]
        public string Username { get; set; }

        [JsonProperty("password")]
        public string Password { get; set; }

        // Android Play Integrity fields.
        [JsonProperty("integrityToken")]
        public string IntegrityToken { get; set; }

        [JsonProperty("requestHash")]
        public string RequestHash { get; set; }

        // iOS App Attest assertion fields.
        [JsonProperty("keyId")]
        public string KeyId { get; set; }

        [JsonProperty("assertionObject")]
        public string AssertionObject { get; set; }
    }

    public sealed class ClientTokenResponse
    {
        [JsonProperty("success")]
        public bool Success { get; set; }

        [JsonProperty("token")]
        public string Token { get; set; }

        [JsonProperty("expiresIn")]
        public int ExpiresIn { get; set; }
    }
}
