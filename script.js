// WEATHER DASHBOARD - JAVASCRIPT UTILITIES

// Load forecast data from CSV and populate table
async function loadForecastData() {
    try {
        const response = await fetch('OUTPUT_DATA/forecast_30days.csv');
        if (!response.ok) {
            console.log('Forecast CSV not found. Using placeholder data.');
            return;
        }

        const text = await response.text();
        const lines = text.trim().split('\n').slice(1); // Skip header

        const tbody = document.querySelector('#forecast-tbody');
        if (!tbody) return;

        // Clear existing rows (except first few)
        tbody.innerHTML = '';

        // Process each line
        lines.forEach((line, index) => {
            const [day, forecast, lower, upper] = line.split(',').map(v => v.trim());

            // Only show first 15 rows in table
            if (index >= 15) return;

            const tr = document.createElement('tr');
            const confidenceLevel = index < 10 ? 'high' : 'medium';

            tr.innerHTML = `
                <td>${day}</td>
                <td class="forecast-value">${forecast}°C</td>
                <td>${lower}°C</td>
                <td>${upper}°C</td>
                <td><span class="confidence-badge ${confidenceLevel}">${confidenceLevel === 'high' ? 'High' : 'Medium'}</span></td>
            `;

            tbody.appendChild(tr);
        });

        console.log('✓ Forecast data loaded successfully');
    } catch (error) {
        console.log('Could not load forecast data:', error.message);
    }
}

// Load summary statistics from CSV
async function loadSummaryStats() {
    try {
        const response = await fetch('OUTPUT_DATA/weather_summary_stats.csv');
        if (!response.ok) {
            console.log('Summary stats CSV not found.');
            return;
        }

        const text = await response.text();
        const lines = text.trim().split('\n').slice(1); // Skip header

        const stats = {};
        lines.forEach(line => {
            const [key, value] = line.split(',').map(v => v.trim());
            stats[key] = value;
        });

        // Update metric cards
        const metricCards = document.querySelectorAll('.metric-card');
        if (metricCards.length >= 4) {
            if (stats.Avg_Temperature) {
                metricCards[0].querySelector('.metric-value').textContent =
                    stats.Avg_Temperature + '°C';
            }
            if (stats.Max_Temperature) {
                metricCards[1].querySelector('.metric-value').textContent =
                    stats.Max_Temperature + '°C';
            }
            if (stats.Min_Temperature) {
                metricCards[2].querySelector('.metric-value').textContent =
                    stats.Min_Temperature + '°C';
            }
            if (stats.Avg_Humidity) {
                metricCards[3].querySelector('.metric-value').textContent =
                    stats.Avg_Humidity + '%';
            }
        }

        console.log('✓ Summary statistics loaded:', stats);
    } catch (error) {
        console.log('Could not load summary stats:', error.message);
    }
}

// Smooth scroll to sections
function setupSmoothScroll() {
    document.querySelectorAll('a[href^="#"]').forEach(anchor => {
        anchor.addEventListener('click', function (e) {
            e.preventDefault();
            const target = document.querySelector(this.getAttribute('href'));
            if (target) {
                target.scrollIntoView({ behavior: 'smooth' });
            }
        });
    });
}

// Add animation to metric cards on scroll
function observeMetricCards() {
    const observer = new IntersectionObserver((entries) => {
        entries.forEach(entry => {
            if (entry.isIntersecting) {
                entry.target.style.opacity = '1';
                entry.target.style.transform = 'translateY(0)';
            }
        });
    }, { threshold: 0.1 });

    document.querySelectorAll('.metric-card').forEach(card => {
        card.style.opacity = '0';
        card.style.transform = 'translateY(10px)';
        card.style.transition = 'opacity 0.6s ease, transform 0.6s ease';
        observer.observe(card);
    });
}

// Log page info
function logPageInfo() {
    console.log('%c🌤️ Weather Data Analytics Dashboard', 'font-size: 18px; color: #3498DB; font-weight: bold;');
    console.log('%cBuilt with R, ggplot2, and ARIMA forecasting', 'color: #7F8C8D; font-style: italic;');
    console.log('%cProject Files:', 'font-weight: bold;');
    console.log('├── index.html (Dashboard)');
    console.log('├── styles.css (Styling)');
    console.log('├── script.js (Interactivity)');
    console.log('├── weather_analysis.R (R Analysis)');
    console.log('├── OUTPUT_IMAGES/ (9 PNG charts)');
    console.log('└── OUTPUT_DATA/ (CSV exports)');
}

// Initialize all functionality
document.addEventListener('DOMContentLoaded', function () {
    console.log('🚀 Initializing Weather Dashboard...');

    // Load data
    loadSummaryStats();
    loadForecastData();

    // Setup interactions
    setupSmoothScroll();
    observeMetricCards();

    // Log info
    logPageInfo();

    console.log('✓ Dashboard initialized successfully!');
});

// Handle chart image loading errors gracefully
document.addEventListener('error', function (e) {
    if (e.target.tagName === 'IMG' && e.target.classList.contains('chart-image')) {
        console.warn('⚠️ Could not load image:', e.target.src);
        e.target.style.border = '2px dashed #E74C3C';
        e.target.alt = 'Image not found - Run R script to generate charts';
    }
}, true);

// Mobile menu toggle (if needed in future)
function toggleMobileMenu() {
    const menu = document.querySelector('.mobile-menu');
    if (menu) {
        menu.classList.toggle('active');
    }
}

// Export data functionality
function exportTableAsCSV(filename, tableSelector) {
    const table = document.querySelector(tableSelector);
    if (!table) return;

    let csv = [];
    const rows = table.querySelectorAll('tr');

    rows.forEach(row => {
        const cols = row.querySelectorAll('td, th');
        const csvRow = [];
        cols.forEach(col => {
            csvRow.push(col.innerText);
        });
        csv.push(csvRow.join(','));
    });

    const csvFile = new Blob([csv.join('\n')], { type: 'text/csv' });
    const csvURL = URL.createObjectURL(csvFile);

    const link = document.createElement('a');
    link.href = csvURL;
    link.download = filename;
    link.click();
}

// Print page functionality
function printDashboard() {
    window.print();
}

// Dark mode toggle (optional)
function toggleDarkMode() {
    const html = document.documentElement;
    const isDark = html.getAttribute('data-theme') === 'dark';
    html.setAttribute('data-theme', isDark ? 'light' : 'dark');
    localStorage.setItem('theme', isDark ? 'light' : 'dark');
}

// Check for saved theme preference
function loadThemePreference() {
    const saved = localStorage.getItem('theme');
    if (saved) {
        document.documentElement.setAttribute('data-theme', saved);
    } else if (window.matchMedia('(prefers-color-scheme: dark)').matches) {
        document.documentElement.setAttribute('data-theme', 'dark');
    }
}

// Initialize theme on page load
loadThemePreference();

// Keyboard shortcuts
document.addEventListener('keydown', function (e) {
    // Ctrl/Cmd + P for print
    if ((e.ctrlKey || e.metaKey) && e.key === 'p') {
        e.preventDefault();
        printDashboard();
    }
});

console.log('✓ script.js loaded successfully!');
