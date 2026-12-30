package com.example.flutter_project_server.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "recipes")
@Getter
@Setter
@NoArgsConstructor
public class Recipe {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, length = 120)
    private String title;

    @Column(name = "member_id", nullable = false, updatable = false)
    private Long memberId;

    @Column(nullable = false, length = 50)
    private String author;

    @Column(nullable = false, columnDefinition = "TEXT")
    private String description;

    @Column(name = "cooking_time", nullable = false)
    private int cookingTime;

    // 사진이 없으면 null이며, 파일 경로 대신 서버가 발급한 이름만 보관한다.
    @Column(name = "image_key", length = 255)
    private String imageKey;

    @Column(nullable = false, updatable = false)
    private int likes = 0;

    // 로그인한 사람마다 달라지는 표시이므로 DB 컬럼으로 저장하지 않는다.
    @Transient
    private boolean likedByMe;
}
