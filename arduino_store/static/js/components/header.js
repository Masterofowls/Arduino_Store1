import { LitElement, html, css } from 'lit';

export class ArduinoHeader extends LitElement {
  static styles = css`
    :host {
      display: block;
    }

    header {
      background: linear-gradient(135deg, #2563eb 0%, #1e40af 100%);
      color: white;
      padding: 1rem 0;
      box-shadow: 0 4px 6px rgba(0, 0, 0, 0.1);
      position: sticky;
      top: 0;
      z-index: 1000;
    }

    .header-container {
      max-width: 1280px;
      margin: 0 auto;
      padding: 0 1rem;
      display: flex;
      justify-content: space-between;
      align-items: center;
    }

    .logo {
      font-size: 1.5rem;
      font-weight: 700;
      display: flex;
      align-items: center;
      gap: 0.5rem;
    }

    .logo-icon {
      width: 32px;
      height: 32px;
      background: rgba(255, 255, 255, 0.2);
      border-radius: 8px;
      display: flex;
      align-items: center;
      justify-content: center;
    }

    nav {
      display: flex;
      gap: 2rem;
      align-items: center;
    }

    nav a {
      color: white;
      text-decoration: none;
      font-weight: 500;
      transition: opacity 0.3s ease;
    }

    nav a:hover {
      opacity: 0.8;
    }

    .right-menu {
      display: flex;
      gap: 1rem;
      align-items: center;
    }

    .cart-icon {
      position: relative;
      cursor: pointer;
    }

    .cart-count {
      position: absolute;
      top: -8px;
      right: -8px;
      background: #10b981;
      color: white;
      border-radius: 50%;
      width: 20px;
      height: 20px;
      display: flex;
      align-items: center;
      justify-content: center;
      font-size: 0.75rem;
      font-weight: 700;
    }

    .mobile-menu-toggle {
      display: none;
      background: none;
      border: none;
      color: white;
      cursor: pointer;
      font-size: 1.5rem;
    }

    @media (max-width: 768px) {
      nav {
        display: none;
      }

      .mobile-menu-toggle {
        display: block;
      }

      .header-container {
        gap: 1rem;
      }
    }
  `;

  static properties = {
    cartCount: { type: Number }
  };

  constructor() {
    super();
    this.cartCount = 0;
  }

  render() {
    return html`
      <header>
        <div class="header-container">
          <div class="logo">
            <div class="logo-icon">🔌</div>
            <span>Arduino Store</span>
          </div>
          
          <nav>
            <a href="#home">Home</a>
            <a href="#products">Products</a>
            <a href="#about">About</a>
            <a href="#contact">Contact</a>
          </nav>

          <div class="right-menu">
            <div class="cart-icon">
              <span style="font-size: 1.5rem; cursor: pointer;">🛒</span>
              ${this.cartCount > 0 ? html`<div class="cart-count">${this.cartCount}</div>` : ''}
            </div>
            <button style="background: rgba(255,255,255,0.2); border: 1px solid white; color: white; padding: 0.5rem 1rem; border-radius: 0.5rem;">Login</button>
            <button class="mobile-menu-toggle">☰</button>
          </div>
        </div>
      </header>
    `;
  }
}

customElements.define('arduino-header', ArduinoHeader);
