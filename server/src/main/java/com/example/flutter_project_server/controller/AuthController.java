package com.example.flutter_project_server.controller;

import com.example.flutter_project_server.dto.SignupRequest;
import com.example.flutter_project_server.dto.SignupResponse;
import com.example.flutter_project_server.service.MemberService;

import lombok.RequiredArgsConstructor;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;

import org.springframework.security.core.Authentication;
import org.springframework.security.web.csrf.CsrfToken;

import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
public class AuthController {

    private final MemberService memberService;

    // 회원가입
    @PostMapping("/signup")
    public ResponseEntity<SignupResponse> signup(
            @RequestBody SignupRequest request
    ) {

        SignupResponse response =
                memberService.signup(request);

        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(response);
    }

    // CSRF 토큰 조회
    @GetMapping("/csrf")
    public CsrfToken csrf(CsrfToken csrfToken) {

        return csrfToken;
    }

    // 로그인한 회원 정보 조회
    @GetMapping("/me")
    public SignupResponse me(
            Authentication authentication
    ) {

        String username = authentication.getName();

        return memberService.findProfile(username);
    }
}