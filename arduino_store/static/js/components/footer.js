import { LitElement, html, css } from 'lit';

export class ArduinoFooter extends LitElement {
  static styles = css`
    :host {
      display: block;
    }

    footer {
      background: #1f2937;
      color: #e5e7eb;
      padding: 3rem 1rem 1rem;
      margin-top: 4rem;
    }

    .footer-content {
      max-width: 1280px;
      margin: 0 auto;
      display: grid;
      grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
      gap: 2rem;
      margin-bottom: 2rem;
    }

    h4 {
      color: white;
      margin-bottom: 1rem;
      font-size: 1.125rem;
    }

    .footer-section ul {
      list-style: none;
      padding: 0;
    }

    .footer-section li {
      margin-bottom: 0.75rem;
    }

    .footer-section a {
      color: #d1d5db;
      text-decoration: none;
      transition: color 0.3s ease;
    }

    .footer-section a:hover {
      color: #2563eb;
    }

    .social-links {
      display: flex;
      gap: 1rem;
      margin-top: 1rem;
    }

    .social-links a {
      display: inline-flex;
      align-items: center;
      justify-content: center;
      width: 40px;
      height: 40px;
      background: rgba(255, 255, 255, 0.1);
      border-radius: 50%;
      transition: all 0.3s ease;
    }

    .social-links a:hover {
      background: #2563eb;
      color: white;
    }

    .newsletter {
      display: flex;
      gap: 0.5rem;
      margin-top: 1rem;
    }

    .newsletter input {
      flex: 1;
      padding: 0.75rem;
      border: none;
      border-radius: 0.375rem;
    }

    .newsletter button {
      padding: 0.75rem 1.5rem;
      background: #2563eb;
      color: white;
      border: none;
      border-radius: 0.375rem;
      cursor: pointer;
      font-weight: 600;
      transition: background 0.3s ease;
    }

    .newsletter button:hover {
      background: #1e40af;
    }

    .footer-bottom {
      border-top: 1px solid #374151;
      padding-top: 2rem;
      display: flex;
      justify-content: space-between;
      align-items: center;
      flex-wrap: wrap;
      gap: 1rem;
    }

    .footer-links {
      display: flex;
      gap: 1.5rem;
      flex-wrap: wrap;
    }

    .footer-links a {
      color: #d1d5db;
      text-decoration: none;
      font-size: 0.875rem;
    }

    .footer-links a:hover {
      color: #2563eb;
    }

    @media (max-width: 768px) {
      .footer-content {
        grid-template-columns: 1fr;
      }

      .footer-bottom {
        flex-direction: column;
        text-align: center;
      }
    }
  `;

  render() {
    return html`
      <footer>
        <div class="footer-content">
          <div class="footer-section">
            <h4>About Us</h4>
            <p>Your trusted source for high-quality Arduino modules and electronics components.</p>
            <div class="social-links">
              <a href="#" title="Facebook">f</a>
              <a href="#" title="Twitter">𝕏</a>
              <a href="#" title="Instagram">📷</a>
              <a href="#" title="LinkedIn">in</a>
            </div>
          </div>

          <div class="footer-section">
            <h4>Quick Links</h4>
            <ul>
              <li><a href="#products">Products</a></li>
              <li><a href="#about">About</a></li>
              <li><a href="#faq">FAQ</a></li>
              <li><a href="#blog">Blog</a></li>
            </ul>
          </div>

          <div class="footer-section">
            <h4>Support</h4>
            <ul>
              <li><a href="#contact">Contact Us</a></li>
              <li><a href="#shipping">Shipping Info</a></li>
              <li><a href="#returns">Returns</a></li>
              <li><a href="#warranty">Warranty</a></li>
            </ul>
          </div>

          <div class="footer-section">
            <h4>Newsletter</h4>
            <p style="margin-bottom: 1rem; font-size: 0.875rem;">Subscribe for the latest updates</p>
            <div class="newsletter">
              <input type="email" placeholder="Your email">
              <button>Subscribe</button>
            </div>
          </div>
        </div>

        <div class="footer-bottom">
          <p>&copy; 2024 Arduino Store. All rights reserved.</p>
          <div class="footer-links">
            <a href="#privacy">Privacy Policy</a>
            <a href="#terms">Terms of Service</a>
            <a href="#cookies">Cookie Policy</a>
          </div>
        </div>
      </footer>
    `;
  }
}

customElements.define('arduino-footer', ArduinoFooter);
