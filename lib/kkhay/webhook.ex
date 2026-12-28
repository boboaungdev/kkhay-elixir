defmodule Kkhay.Webhook do
  @moduledoc """
  Cryptographic HMAC-SHA256 signature verification for K Khay IPN webhooks.
  """

  import Bitwise

  alias Kkhay.SignatureError

  @doc """
  Verifies the cryptographic HMAC-SHA256 signature sent with incoming K Khay IPN webhooks.

  Returns `true` if the signature is authentic and untampered.
  """
  @spec verify_signature(binary(), binary() | nil, binary() | nil) :: boolean()
  def verify_signature(payload, signature, webhook_secret)
      when is_binary(payload) and is_binary(signature) and is_binary(webhook_secret) do
    secret = String.trim(webhook_secret)
    sig = signature |> String.trim() |> String.downcase()

    if secret == "" or sig == "" do
      false
    else
      expected_hex =
        :crypto.mac(:hmac, :sha256, secret, payload)
        |> Base.encode16(case: :lower)

      secure_compare(expected_hex, sig)
    end
  rescue
    _ -> false
  end

  def verify_signature(_payload, _signature, _webhook_secret), do: false

  @doc """
  Validates and parses an incoming raw webhook body.
  Returns `{:ok, event_map}` on success or `{:error, %SignatureError{}}` on invalid signature.
  """
  @spec parse_event(binary(), binary() | nil, binary() | nil) :: {:ok, map()} | {:error, any()}
  def parse_event(raw_body, signature, webhook_secret) do
    if verify_signature(raw_body, signature, webhook_secret) do
      case Jason.decode(raw_body) do
        {:ok, map} -> {:ok, map}
        {:error, reason} -> {:error, reason}
      end
    else
      {:error, %SignatureError{}}
    end
  end

  defp secure_compare(a, b) when byte_size(a) == byte_size(b) do
    secure_compare(a, b, 0) == 0
  end

  defp secure_compare(_, _), do: false

  defp secure_compare(<<x, rest_a::binary>>, <<y, rest_b::binary>>, acc) do
    secure_compare(rest_a, rest_b, bor(acc, bxor(x, y)))
  end

  defp secure_compare(<<>>, <<>>, acc), do: acc
end
