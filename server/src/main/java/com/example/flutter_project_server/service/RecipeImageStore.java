package com.example.flutter_project_server.service;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

import javax.imageio.ImageIO;
import javax.imageio.ImageReader;
import javax.imageio.stream.MemoryCacheImageInputStream;
import java.awt.Color;
import java.awt.image.BufferedImage;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.LinkOption;
import java.nio.file.Path;
import java.nio.file.StandardOpenOption;
import java.util.Locale;
import java.util.UUID;

@Service
public class RecipeImageStore {
    private final Path root;
    private static final System.Logger LOG = System.getLogger(RecipeImageStore.class.getName());

    public RecipeImageStore(@Value("${myeon.images.dir:${user.home}/.myeonlab/recipe-images}") String directory) {
        root = Path.of(directory).toAbsolutePath().normalize();
    }

    private ResponseStatusException invalid() {
        return new ResponseStatusException(HttpStatus.BAD_REQUEST, "유효한 JPG 또는 PNG 사진이 필요합니다.");
    }

    private BufferedImage decode(MultipartFile file) {
        if (file.isEmpty()) throw invalid();
        if (file.getSize() > 5L * 1024 * 1024) {
            throw new ResponseStatusException(HttpStatus.valueOf(413));
        }
        String name = file.getOriginalFilename();
        if (name == null) throw invalid();
        name = name.toLowerCase(Locale.ROOT);
        boolean png = name.endsWith(".png");
        if (!png && !name.endsWith(".jpg") && !name.endsWith(".jpeg")) throw invalid();
        String format = png ? "png" : "jpeg";
        if (!("image/" + format).equalsIgnoreCase(file.getContentType())) throw invalid();

        // 파일명만 믿지 않고 실제 형식과 크기를 확인한 다음 픽셀을 읽는다.
        try (var stream = file.getInputStream();
             var input = new MemoryCacheImageInputStream(stream)) {
            var readers = ImageIO.getImageReaders(input);
            if (!readers.hasNext()) throw invalid();
            ImageReader reader = readers.next();
            try {
                if (!format.equalsIgnoreCase(reader.getFormatName())) throw invalid();
                reader.setInput(input, true, true);
                int w = reader.getWidth(0);
                int h = reader.getHeight(0);
                if (w > 8192 || h > 8192 || (long) w * h > 16_000_000) throw invalid();
                reader.addIIOReadWarningListener((source, message) -> { throw invalid(); });
                BufferedImage image = reader.read(0);
                if (image == null) throw invalid();
                return image;
            } finally {
                reader.dispose();
            }
        } catch (IOException | IllegalArgumentException e) {
            throw invalid();
        }
    }

    public String store(MultipartFile file) {
        BufferedImage image = decode(file);
        // 사진만 다시 인코딩하여 원본 파일명과 위치 정보 등은 저장하지 않는다.
        int width = image.getWidth();
        int height = image.getHeight();
        double scale = Math.min(1.0, 1920.0 / Math.max(width, height));
        BufferedImage output = new BufferedImage(Math.max(1, (int)(width * scale)),
                Math.max(1, (int)(height * scale)), BufferedImage.TYPE_INT_RGB);
        var graphics = output.createGraphics();
        try {
            graphics.drawImage(image, 0, 0, output.getWidth(), output.getHeight(), Color.WHITE, null);
        } finally {
            graphics.dispose();
        }
        String key = UUID.randomUUID() + ".jpg";
        boolean created = false;
        try {
            Files.createDirectories(root);
            try (var stream = Files.newOutputStream(root.resolve(key), StandardOpenOption.CREATE_NEW)) {
                created = true;
                if (!ImageIO.write(output, "jpeg", stream)) throw new IOException();
            }
            return key;
        } catch (IOException e) {
            if (created) remove(key);
            throw new ResponseStatusException(HttpStatus.INTERNAL_SERVER_ERROR, "사진을 저장하지 못했습니다.");
        }
    }

    private boolean validKey(String key) {
        return key != null && key.matches("[a-f0-9]{8}(-[a-f0-9]{4}){3}-[a-f0-9]{12}\\.jpg");
    }

    public byte[] read(String key) {
        if (!validKey(key) || !Files.isRegularFile(root.resolve(key), LinkOption.NOFOLLOW_LINKS)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND);
        }
        try {
            return Files.readAllBytes(root.resolve(key));
        } catch (IOException ex) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND);
        }
    }

    private void remove(String key) {
        if (!validKey(key)) return;
        try {
            Files.deleteIfExists(root.resolve(key));
        } catch (IOException e) {
            LOG.log(System.Logger.Level.WARNING, "사진 파일 정리 실패: " + key);
        }
    }

    // DB 변경 성공 시 이전 파일만, 저장 취소 시 새 파일만 정리한다.
    public void onCompletion(String oldKey, String newKey) {
        TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
            @Override
            public void afterCompletion(int status) {
                if (status == STATUS_COMMITTED) remove(oldKey);
                if (status == STATUS_ROLLED_BACK) remove(newKey);
            }
        });
    }
}
