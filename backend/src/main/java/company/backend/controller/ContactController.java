package company.backend.controller;

import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import company.backend.dto.ContactMessageRequest;
import company.backend.dto.ContactMessageResponse;
import company.backend.service.ContactMessageService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;

/**
 * Public endpoint backing the website contact form.
 *
 * <p>The controller only adapts the HTTP request; validation, abuse protection
 * and persistence are handled by {@link ContactMessageService}.
 */
@RestController
@RequestMapping(path = "/api/contact", produces = MediaType.APPLICATION_JSON_VALUE)
public class ContactController {

	private final ContactMessageService contactMessageService;

	public ContactController(ContactMessageService contactMessageService) {
		this.contactMessageService = contactMessageService;
	}

	/**
	 * The rate-limit key is the client address as seen by the servlet container.
	 * {@code X-Forwarded-For} is deliberately not read here: any caller can set it,
	 * so trusting it would let one client rotate fake addresses past the limit.
	 * Behind a reverse proxy, {@code server.forward-headers-strategy=native} makes
	 * Tomcat replace the remote address with the forwarded one only when the
	 * request arrives from a trusted internal proxy address.
	 */
	@PostMapping(consumes = MediaType.APPLICATION_JSON_VALUE)
	public ResponseEntity<ContactMessageResponse> submit(@Valid @RequestBody ContactMessageRequest request,
			HttpServletRequest httpRequest) {
		ContactMessageResponse receipt = this.contactMessageService.submit(request, httpRequest.getRemoteAddr());
		return ResponseEntity.status(HttpStatus.CREATED).body(receipt);
	}
}
