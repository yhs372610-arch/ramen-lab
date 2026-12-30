package com.example.flutter_project_server.service;

import com.example.flutter_project_server.dto.SignupRequest;
import com.example.flutter_project_server.dto.SignupResponse;
import com.example.flutter_project_server.entity.Member;
import com.example.flutter_project_server.repository.MemberRepository;

import lombok.RequiredArgsConstructor;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import java.nio.charset.StandardCharsets;
import java.util.Locale;

@Service
@RequiredArgsConstructor
public class MemberService {

    private final MemberRepository memberRepository;
    private final PasswordEncoder passwordEncoder;

    // 회원가입
    public SignupResponse signup(SignupRequest request) {

        if (request.getUsername() == null ||
                request.getUsername().isBlank()) {

            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "아이디를 입력해 주세요."
            );
        }

        String username = request.getUsername()
                .trim()
                .toLowerCase(Locale.ROOT);

        if (!username.matches("[a-z0-9_]{3,30}")) {

            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "아이디는 영문, 숫자, 밑줄 3~30자입니다."
            );
        }

        String password = request.getPassword();

        if (password == null ||
                password.isBlank() ||
                password.length() < 12 ||
                password.getBytes(StandardCharsets.UTF_8).length > 72) {

            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "비밀번호는 12자 이상, 72바이트 이하여야 합니다."
            );
        }

        if (request.getNickname() == null ||
                request.getNickname().isBlank() ||
                request.getNickname().trim().length() > 50) {

            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "닉네임을 올바르게 입력해 주세요."
            );
        }

        if (memberRepository.existsByUsername(username)) {

            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "이미 사용 중인 아이디입니다."
            );
        }

        Member member = new Member();

        member.setUsername(username);

        member.setNickname(
                request.getNickname().trim()
        );

        member.setPasswordHash(
                passwordEncoder.encode(request.getPassword())
        );

        Member savedMember;

        try {

            savedMember = memberRepository.save(member);

        } catch (DataIntegrityViolationException e) {

            throw new ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "회원 정보를 등록할 수 없습니다."
            );
        }

        return new SignupResponse(
                savedMember.getId(),
                savedMember.getUsername(),
                savedMember.getNickname()
        );
    }

    // NEW: 로그인한 회원 정보 조회
    public SignupResponse findProfile(String username) {

        Member member = memberRepository
                .findByUsername(username)

                .orElseThrow(() ->
                        new ResponseStatusException(
                                HttpStatus.NOT_FOUND,
                                "회원이 존재하지 않습니다."
                        )
                );

        return new SignupResponse(
                member.getId(),
                member.getUsername(),
                member.getNickname()
        );
    }
}