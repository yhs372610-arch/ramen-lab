-- 서버를 한 번 실행해 테이블이 만들어진 뒤, 새 DB에 한 번만 실행한다.
-- 엔티티가 연관관계 대신 ID 컬럼을 사용하므로 JPA 자동 생성만으로는 외래키가 만들어지지 않는다.
ALTER TABLE recipes ADD CONSTRAINT fk_recipe_user FOREIGN KEY (member_id) REFERENCES users(id);
ALTER TABLE recipe_likes ADD CONSTRAINT fk_like_user FOREIGN KEY (member_id) REFERENCES users(id), ADD CONSTRAINT fk_like_recipe FOREIGN KEY (recipe_id) REFERENCES recipes(id) ON DELETE CASCADE;
ALTER TABLE comments ADD CONSTRAINT fk_comment_user FOREIGN KEY (member_id) REFERENCES users(id), ADD CONSTRAINT fk_comment_recipe FOREIGN KEY (recipe_id) REFERENCES recipes(id) ON DELETE CASCADE;
