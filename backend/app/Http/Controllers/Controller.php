<?php

namespace App\Http\Controllers;

abstract class Controller
{
    /**
     * Mask email address for privacy in OTP responses.
     */
    protected function maskEmail(string $email): string
    {
        $parts = explode('@', $email);
        if (count($parts) !== 2) {
            return '****@****';
        }

        $username = $parts[0];
        $domain = $parts[1];
        $len = strlen($username);

        if ($len <= 2) {
            $maskedUsername = substr($username, 0, 1) . '*';
        } else {
            $maskedUsername = substr($username, 0, 1) . str_repeat('*', min(4, $len - 2)) . substr($username, -1);
        }

        return $maskedUsername . '@' . $domain;
    }
}
