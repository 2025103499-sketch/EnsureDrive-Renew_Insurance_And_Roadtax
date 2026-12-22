package com.ensuredrive.controller;

import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.sql.SQLException;
import java.time.Duration;
import java.time.Instant;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import com.ensuredrive.dao.CustomerDAO;
import com.ensuredrive.model.Customer;

@WebServlet("/SocialLoginServlet")
public class SocialLoginServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    // Optional local fallback placeholders. Recommended: set via Heroku Config Vars / Environment Variables.
    private static final String DEFAULT_GOOGLE_CLIENT_ID = "";
    private static final String DEFAULT_FACEBOOK_APP_ID = "";
    private static final String DEFAULT_FACEBOOK_APP_SECRET = "";

    private static final Pattern EMAIL_PATTERN =
            Pattern.compile("^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$");

    private static final HttpClient HTTP_CLIENT = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(10))
            .build();

    public static String getGoogleClientId() {
        return readConfig("GOOGLE_CLIENT_ID", DEFAULT_GOOGLE_CLIENT_ID);
    }

    public static String getFacebookAppId() {
        return readConfig("FACEBOOK_APP_ID", DEFAULT_FACEBOOK_APP_ID);
    }

    private static String getFacebookAppSecret() {
        return readConfig("FACEBOOK_APP_SECRET", DEFAULT_FACEBOOK_APP_SECRET);
    }

    private static String readConfig(String key, String fallback) {
        String env = System.getenv(key);
        if (env != null && !env.trim().isEmpty()) {
            return env.trim();
        }
        String prop = System.getProperty(key);
        if (prop != null && !prop.trim().isEmpty()) {
            return prop.trim();
        }
        return (fallback != null) ? fallback.trim() : "";
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        response.sendRedirect(request.getContextPath() + "/login.jsp?tab=customer");
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {

        request.setCharacterEncoding("UTF-8");

        String provider = request.getParameter("provider");
        if (provider == null || provider.trim().isEmpty()) {
            forwardWithError(request, response, null,
                    "Unsupported authentication provider. Please select a valid sign-in method.");
            return;
        }

        String normalizedProvider = provider.trim().toLowerCase();

        try {
            if ("email".equals(normalizedProvider)) {
                handleEmailContinue(request, response);
                return;
            }

            VerifiedProfile profile;
            if ("google".equals(normalizedProvider)) {
                String idToken = request.getParameter("credential");
                profile = verifyGoogleIdToken(idToken);
            } else if ("facebook".equals(normalizedProvider)) {
                String accessToken = request.getParameter("credential");
                profile = verifyFacebookAccessToken(accessToken);
            } else {
                forwardWithError(request, response, null,
                        "Unsupported authentication provider: " + provider + ". Please choose Google, Facebook, or Email.");
                return;
            }

            completeSocialSignIn(request, response, profile);

        } catch (IllegalArgumentException | SecurityException e) {
            forwardWithError(request, response, request.getParameter("email"), e.getMessage());
        } catch (SQLException e) {
            e.printStackTrace();
            forwardWithError(request, response, request.getParameter("email"),
                    "A database error occurred during authentication. Please try again later.");
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            forwardWithError(request, response, request.getParameter("email"),
                    "Authentication request was interrupted. Please try again.");
        } catch (IOException e) {
            e.printStackTrace();
            forwardWithError(request, response, request.getParameter("email"),
                    "Unable to reach the external authentication server. Please check your connection and try again.");
        }
    }

    // Email-first verification: checks whether an account exists without bypassing password security
    private void handleEmailContinue(HttpServletRequest request, HttpServletResponse response)
            throws SQLException, ServletException, IOException {

        String email = request.getParameter("email");
        if (email == null || email.trim().isEmpty() || !EMAIL_PATTERN.matcher(email.trim()).matches()) {
            throw new IllegalArgumentException("Please enter a valid email address.");
        }

        String cleanEmail = email.trim().toLowerCase();
        CustomerDAO custDAO = new CustomerDAO();

        if (custDAO.emailExists(cleanEmail)) {
            request.setAttribute("tab", "customer");
            request.setAttribute("email", cleanEmail);
            request.setAttribute("focusPassword", Boolean.TRUE);
            request.setAttribute("info", "Account found for " + cleanEmail + ". Please enter your password to sign in.");
            request.getRequestDispatcher("/login.jsp").forward(request, response);
        } else {
            HttpSession session = request.getSession(true);
            session.setAttribute("socialEmail", cleanEmail);
            session.setAttribute("socialName", "");
            session.setAttribute("socialProvider", "Email");
            response.sendRedirect(request.getContextPath() + "/register.jsp");
        }
    }

    private void completeSocialSignIn(HttpServletRequest request, HttpServletResponse response, VerifiedProfile profile)
            throws SQLException, IOException {

        CustomerDAO custDAO = new CustomerDAO();
        Customer existingCustomer = custDAO.findByEmail(profile.email);

        if (existingCustomer != null) {
            // Invalidate previous session so Customer & Admin sessions never mix
            HttpSession oldSession = request.getSession(false);
            if (oldSession != null) {
                oldSession.invalidate();
            }

            HttpSession session = request.getSession(true);
            session.setAttribute("customer", existingCustomer);
            session.setAttribute("userRole", "CUSTOMER");
            session.setAttribute("userName", existingCustomer.getName());
            session.setAttribute("userEmail", existingCustomer.getEmail());
            session.setAttribute("loginProvider", profile.provider);

            response.sendRedirect(request.getContextPath() + "/customer/dashboard.jsp");
        } else {
            // Redirect new social user to register.jsp with verified email & name pre-filled
            // (ensures required DB columns such as IC number, age >= 18, phone & address are completed)
            HttpSession session = request.getSession(true);
            session.setAttribute("socialEmail", profile.email);
            session.setAttribute("socialName", profile.name);
            session.setAttribute("socialProvider", profile.provider);

            response.sendRedirect(request.getContextPath() + "/register.jsp");
        }
    }

    private VerifiedProfile verifyGoogleIdToken(String idToken) throws IOException, InterruptedException {
        String googleClientId = getGoogleClientId();
        if (googleClientId.isEmpty()) {
            throw new IllegalArgumentException(
                    "Google Sign-In is not configured on this server. Please set the GOOGLE_CLIENT_ID environment variable or sign in with your email and password.");
        }

        if (idToken == null || idToken.trim().isEmpty()) {
            throw new IllegalArgumentException("Google authentication failed: Missing ID token.");
        }

        String url = "https://oauth2.googleapis.com/tokeninfo?id_token="
                + URLEncoder.encode(idToken.trim(), StandardCharsets.UTF_8);

        HttpResponse<String> res = sendGet(url);
        if (res.statusCode() != 200) {
            throw new SecurityException("Invalid or expired Google Sign-In token. Please try again.");
        }

        String body = res.body();
        String aud = extractJsonString(body, "aud");
        String iss = extractJsonString(body, "iss");
        String exp = extractJsonString(body, "exp");
        String emailVerified = extractJsonString(body, "email_verified");
        String email = extractJsonString(body, "email");
        String name = extractJsonString(body, "name");

        if (aud == null || !googleClientId.equals(aud)) {
            throw new SecurityException("Security validation failed: Google token audience mismatch.");
        }

        if (iss == null || (!"https://accounts.google.com".equals(iss) && !"accounts.google.com".equals(iss))) {
            throw new SecurityException("Security validation failed: Invalid Google token issuer.");
        }

        if (exp != null && !exp.isEmpty()) {
            try {
                long expEpoch = Long.parseLong(exp);
                if (expEpoch <= Instant.now().getEpochSecond()) {
                    throw new SecurityException("Your Google Sign-In session has expired. Please try again.");
                }
            } catch (NumberFormatException e) {
                throw new SecurityException("Security validation failed: Invalid Google token expiration claim.");
            }
        }

        if (!"true".equalsIgnoreCase(emailVerified)) {
            throw new SecurityException(
                    "Your Google email address is not verified. Please verify your email with Google before signing in.");
        }

        if (email == null || email.trim().isEmpty()) {
            throw new IllegalArgumentException(
                    "Google account did not return an email address. Please ensure email permission is granted.");
        }

        return new VerifiedProfile("Google", email.trim().toLowerCase(), (name != null) ? name.trim() : "");
    }

    private VerifiedProfile verifyFacebookAccessToken(String accessToken) throws IOException, InterruptedException {
        String fbAppId = getFacebookAppId();
        if (fbAppId.isEmpty()) {
            throw new IllegalArgumentException(
                    "Facebook Sign-In is not configured on this server. Please set the FACEBOOK_APP_ID environment variable or sign in with your email and password.");
        }

        if (accessToken == null || accessToken.trim().isEmpty()) {
            throw new IllegalArgumentException("Facebook authentication failed: Missing access token.");
        }

        String trimmedToken = accessToken.trim();

        // Optional strict token ownership verification when FACEBOOK_APP_SECRET is set
        String fbAppSecret = getFacebookAppSecret();
        if (!fbAppSecret.isEmpty()) {
            String appAccessToken = fbAppId + "|" + fbAppSecret;
            String debugUrl = "https://graph.facebook.com/debug_token?input_token="
                    + URLEncoder.encode(trimmedToken, StandardCharsets.UTF_8)
                    + "&access_token=" + URLEncoder.encode(appAccessToken, StandardCharsets.UTF_8);

            HttpResponse<String> debugRes = sendGet(debugUrl);
            if (debugRes.statusCode() != 200) {
                throw new SecurityException("Unable to validate Facebook access token. Please try again.");
            }

            String isValid = extractJsonString(debugRes.body(), "is_valid");
            String appId = extractJsonString(debugRes.body(), "app_id");
            if (!"true".equalsIgnoreCase(isValid) || !fbAppId.equals(appId)) {
                throw new SecurityException(
                        "Security validation failed: Facebook token does not belong to this application.");
            }
        }

        String profileUrl = "https://graph.facebook.com/me?fields=id,name,email&access_token="
                + URLEncoder.encode(trimmedToken, StandardCharsets.UTF_8);

        HttpResponse<String> res = sendGet(profileUrl);
        if (res.statusCode() != 200) {
            throw new SecurityException("Invalid or expired Facebook access token. Please try again.");
        }

        String body = res.body();
        String email = extractJsonString(body, "email");
        String name = extractJsonString(body, "name");

        if (email == null || email.trim().isEmpty()) {
            throw new IllegalArgumentException(
                    "Facebook account did not share an email address. Please grant email permission or sign in using another method.");
        }

        return new VerifiedProfile("Facebook", email.trim().toLowerCase(), (name != null) ? name.trim() : "");
    }

    private HttpResponse<String> sendGet(String url) throws IOException, InterruptedException {
        HttpRequest req = HttpRequest.newBuilder()
                .uri(URI.create(url))
                .timeout(Duration.ofSeconds(10))
                .GET()
                .build();
        return HTTP_CLIENT.send(req, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
    }

    private String extractJsonString(String json, String key) {
        if (json == null || key == null) {
            return null;
        }
        String regex = "\"" + Pattern.quote(key) + "\"\\s*:\\s*(?:\"((?:\\\\.|[^\"\\\\])*)\"|([^,}\\s]+))";
        Matcher matcher = Pattern.compile(regex).matcher(json);
        if (!matcher.find()) {
            return null;
        }
        if (matcher.group(1) != null) {
            return unescapeJson(matcher.group(1));
        }
        String primitive = matcher.group(2);
        return "null".equalsIgnoreCase(primitive) ? null : primitive;
    }

    private String unescapeJson(String input) {
        StringBuilder sb = new StringBuilder(input.length());
        for (int i = 0; i < input.length(); i++) {
            char ch = input.charAt(i);
            if (ch == '\\' && i + 1 < input.length()) {
                char next = input.charAt(++i);
                switch (next) {
                    case '"':  sb.append('"'); break;
                    case '\\': sb.append('\\'); break;
                    case '/':  sb.append('/'); break;
                    case 'b':  sb.append('\b'); break;
                    case 'f':  sb.append('\f'); break;
                    case 'n':  sb.append('\n'); break;
                    case 'r':  sb.append('\r'); break;
                    case 't':  sb.append('\t'); break;
                    case 'u':
                        if (i + 4 < input.length()) {
                            String hex = input.substring(i + 1, i + 5);
                            try {
                                sb.append((char) Integer.parseInt(hex, 16));
                                i += 4;
                            } catch (NumberFormatException ignored) {
                                sb.append("\\u").append(hex);
                                i += 4;
                            }
                        } else {
                            sb.append("\\u");
                        }
                        break;
                    default:
                        sb.append(next);
                        break;
                }
            } else {
                sb.append(ch);
            }
        }
        return sb.toString();
    }

    private void forwardWithError(HttpServletRequest request, HttpServletResponse response,
                                  String email, String errorMessage) throws ServletException, IOException {
        request.setAttribute("tab", "customer");
        request.setAttribute("email", (email != null) ? email : "");
        request.setAttribute("error", errorMessage);
        request.getRequestDispatcher("/login.jsp").forward(request, response);
    }

    private static class VerifiedProfile {
        final String provider;
        final String email;
        final String name;

        VerifiedProfile(String provider, String email, String name) {
            this.provider = provider;
            this.email = email;
            this.name = name;
        }
    }
}