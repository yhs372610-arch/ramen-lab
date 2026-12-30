package com.example.flutter_project_server.service;

import com.example.flutter_project_server.entity.Member;
import com.example.flutter_project_server.repository.MemberRepository;

import lombok.RequiredArgsConstructor;

import org.springframework.security.core.userdetails.User;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.core.userdetails.UsernameNotFoundException;

import org.springframework.stereotype.Service;

import java.util.Locale;

@Service
@RequiredArgsConstructor
public class MemberDetailService implements UserDetailsService {

    private final MemberRepository memberRepository;

    @Override
    public UserDetails loadUserByUsername(String username)
            throws UsernameNotFoundException {


        String loginId = username.trim()
                .toLowerCase(Locale.ROOT);

        Member member = memberRepository.findByUsername(loginId)
                .orElseThrow(() ->
                        new UsernameNotFoundException(
                                "회원이 존재하지 않습니다."
                        )
                );


        return User.builder()
                .username(member.getUsername())
                .password(member.getPasswordHash())
                .roles("USER")
                .build();
    }
}