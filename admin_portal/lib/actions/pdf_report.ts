import PDFDocument from "pdfkit";

export interface PdfReportParams {
  deviceId: string;
  deviceName?: string;
  dateLabel: string;
  activities: any[];
  inventoryMap: Record<string, any>;
  summary: {
    totalConsumed: number;
    totalRefilled: number;
    totalEvents: number;
    materialsCount: number;
  };
}

/**
 * Builds a vector PDF report buffer using pdfkit.
 * Clean, light/white executive palette matching the email layout.
 * Omit all redundant technical SES headers/footers and confidentiality boilerplate.
 */
export async function generateReportPdfBuffer(params: PdfReportParams): Promise<Buffer> {
  const { deviceId, deviceName = deviceId, dateLabel, activities, inventoryMap, summary } = params;

  return new Promise((resolve, reject) => {
    try {
      const doc = new PDFDocument({
        size: "A4",
        margin: 36,
        bufferPages: true,
        info: {
          Title: `KitchenOS Executive Report - ${deviceId} - ${dateLabel}`,
          Author: "KitchenOS Fleet Intelligence",
          Subject: "Appliance Inventory & Activity Audit",
          Creator: "KitchenOS Automated Report Engine",
        },
      });

      const chunks: Buffer[] = [];
      doc.on("data", (chunk: Buffer) => chunks.push(chunk));
      doc.on("end", () => resolve(Buffer.concat(chunks)));
      doc.on("error", (err: Error) => reject(err));

      const pageWidth = 595.28;
      const pageHeight = 841.89;
      const margin = 36;
      const contentWidth = pageWidth - margin * 2; // 523.28 pt

      // --- PAGE 1 HEADER ---
      // Top accent gradient bar
      doc.rect(margin, margin, contentWidth, 4).fill("#059669");

      // Brand Title & Subtitle
      let y = margin + 14;
      doc.fillColor("#0F172A").font("Helvetica-Bold").fontSize(20).text("Kitchen", margin, y, { continued: true });
      doc.fillColor("#059669").text("OS");
      doc.fillColor("#64748B").font("Helvetica-Bold").fontSize(8.5).text("SMART KITCHEN INTELLIGENCE • EXECUTIVE AUDIT", margin, y + 22);

      // Date Badge (Right-aligned)
      doc.fillColor("#15803D").font("Helvetica-Bold").fontSize(10);
      const dateText = `Cycle: ${dateLabel} (IST)`;
      doc.text(dateText, margin, y + 4, { width: contentWidth, align: "right" });
      doc.fillColor("#64748B").font("Helvetica").fontSize(7.5).text("Full 24-Hour Automated Cycle", margin, y + 18, { width: contentWidth, align: "right" });

      // Appliance Meta Card
      y = margin + 46;
      doc.roundedRect(margin, y, contentWidth, 36, 6).fillAndStroke("#F8FAFC", "#E2E8F0");
      
      const colW = contentWidth / 4;
      // Item 1: Device ID
      doc.fillColor("#64748B").font("Helvetica-Bold").fontSize(7).text("TARGET APPLIANCE", margin + 10, y + 7);
      doc.fillColor("#0F172A").font("Helvetica-Bold").fontSize(9).text(deviceId, margin + 10, y + 18, { width: colW - 14, ellipsis: true });

      // Item 2: Device Name
      doc.fillColor("#64748B").font("Helvetica-Bold").fontSize(7).text("APPLIANCE NAME", margin + colW + 6, y + 7);
      doc.fillColor("#0F172A").font("Helvetica-Bold").fontSize(9).text(deviceName, margin + colW + 6, y + 18, { width: colW - 14, ellipsis: true });

      // Item 3: Hardware Channels
      doc.fillColor("#64748B").font("Helvetica-Bold").fontSize(7).text("HARDWARE CHANNELS", margin + colW * 2 + 6, y + 7);
      doc.fillColor("#0F172A").font("Helvetica-Bold").fontSize(9).text("6 Load Cells (HX711)", margin + colW * 2 + 6, y + 18);

      // Item 4: Operational State
      doc.fillColor("#64748B").font("Helvetica-Bold").fontSize(7).text("OPERATIONAL STATE", margin + colW * 3 + 6, y + 7);
      doc.fillColor("#059669").font("Helvetica-Bold").fontSize(9).text("Active Telemetry", margin + colW * 3 + 6, y + 18);

      // --- 4 KPI SUMMARY CARDS ---
      y += 44;
      const kpiW = (contentWidth - 18) / 4;
      const kpiH = 46;

      const kpis = [
        { label: "TOTAL CONSUMED", val: `${summary.totalConsumed.toFixed(1)} g`, sub: "Net dispenses", bg: "#F0FDF4", border: "#BBF7D0", col: "#059669" },
        { label: "TOTAL REFILLED", val: `${summary.totalRefilled.toFixed(1)} g`, sub: "Restock batches", bg: "#F0F9FF", border: "#BAE6FD", col: "#0284C7" },
        { label: "ACTIVE SPICES", val: `${summary.materialsCount}`, sub: "Monitored containers", bg: "#FFFBEB", border: "#FDE68A", col: "#D97706" },
        { label: "SCALE EVENTS", val: `${summary.totalEvents}`, sub: "Events in period", bg: "#FAF5FF", border: "#E9D5FF", col: "#7C3AED" },
      ];

      kpis.forEach((kpi, idx) => {
        const kX = margin + idx * (kpiW + 6);
        doc.roundedRect(kX, y, kpiW, kpiH, 6).fillAndStroke(kpi.bg, kpi.border);
        doc.fillColor(kpi.col).font("Helvetica-Bold").fontSize(7).text(kpi.label, kX + 8, y + 6);
        doc.fillColor(kpi.col).font("Helvetica-Bold").fontSize(13).text(kpi.val, kX + 8, y + 16);
        doc.fillColor("#64748B").font("Helvetica").fontSize(6.5).text(kpi.sub, kX + 8, y + 33);
      });

      // --- SECTION 1: INVENTORY STOCK & BALANCE SHEET ---
      y += 56;
      doc.fillColor("#0F172A").font("Helvetica-Bold").fontSize(9.5).text("SECTION 1: INVENTORY STOCK & BALANCE SHEET", margin, y);
      y += 14;

      // Table Header
      const invCols = [
        { name: "Spice / Material", w: 98, align: "left" },
        { name: "Remaining", w: 56, align: "right" },
        { name: "Capacity", w: 56, align: "right" },
        { name: "Stock %", w: 46, align: "right" },
        { name: "Consumed", w: 56, align: "right" },
        { name: "Refilled", w: 56, align: "right" },
        { name: "Weekly Limit", w: 58, align: "right" },
        { name: "Budget & Health Status", w: 97.28, align: "center" },
      ];

      doc.rect(margin, y, contentWidth, 16).fill("#0F172A");
      let curX = margin;
      invCols.forEach(c => {
        doc.fillColor("#FFFFFF").font("Helvetica-Bold").fontSize(7).text(c.name, curX + 4, y + 4.5, {
          width: c.w - 8,
          align: c.align as any,
        });
        curX += c.w;
      });
      y += 16;

      // Calculate material balance stats
      const materialStats: Record<string, { consumed: number; refilled: number; lastType: string; lastTime: number }> = {};
      activities.forEach(act => {
        const mat = act.material || act.materialName || "Unknown";
        if (!materialStats[mat]) {
          materialStats[mat] = { consumed: 0, refilled: 0, lastType: "", lastTime: 0 };
        }
        const amt = Math.abs(Number(act.amount || act.weightDelta || 0));
        const type = (act.type || act.eventType || "").toLowerCase();
        if (type === "consumption") materialStats[mat].consumed += amt;
        if (type === "refill") materialStats[mat].refilled += amt;
        const ts = Number(act.timestamp || act.rawTimestamp || 0);
        if (ts >= materialStats[mat].lastTime) {
          materialStats[mat].lastTime = ts;
          materialStats[mat].lastType = type.toUpperCase();
        }
      });

      // Monitored items list
      const spiceList = Object.keys(inventoryMap).length > 0 
        ? Object.keys(inventoryMap) 
        : Object.keys(materialStats).length > 0 
          ? Object.keys(materialStats) 
          : ["Sugar", "Jaggery", "Salt", "Ghee", "Coconut Oil", "Till Oil"];

      spiceList.forEach((spice, idx) => {
        const inv = inventoryMap[spice] || {};
        const remaining = inv.currentWeight !== undefined ? Number(inv.currentWeight) : 0;
        const capacity = Number(inv.containerCapacity || 1000.0);
        const stockPct = capacity > 0 ? Math.round((remaining / capacity) * 100) : 0;
        const consumed = materialStats[spice]?.consumed || 0;
        const refilled = materialStats[spice]?.refilled || 0;
        const limit = Number(inv.weeklyLimit || 50.0);

        let statusText = "HEALTHY";
        let statusBg = "#DCFCE7";
        let statusCol = "#166534";

        if (consumed > limit && limit > 0) {
          const exceedPct = Math.round((consumed / limit) * 100);
          statusText = `EXCEEDED (${exceedPct}%)`;
          statusBg = "#FEE2E2";
          statusCol = "#DC2626";
        } else if (stockPct <= 10) {
          statusText = "DEPLETED / REFILL";
          statusBg = "#FEE2E2";
          statusCol = "#DC2626";
        } else if (stockPct <= 25) {
          statusText = "LOW STOCK";
          statusBg = "#FEF3C7";
          statusCol = "#D97706";
        }

        const rowBg = idx % 2 === 1 ? "#F8FAFC" : "#FFFFFF";
        doc.rect(margin, y, contentWidth, 16).fill(rowBg);

        curX = margin;
        // Col 1: Name
        doc.fillColor("#0F172A").font("Helvetica-Bold").fontSize(7.5).text(spice, curX + 4, y + 4.5, { width: invCols[0].w - 8 });
        curX += invCols[0].w;

        // Col 2: Remaining
        doc.fillColor("#334155").font("Helvetica").fontSize(7.5).text(`${remaining.toFixed(1)} g`, curX + 4, y + 4.5, { width: invCols[1].w - 8, align: "right" });
        curX += invCols[1].w;

        // Col 3: Capacity
        doc.fillColor("#64748B").font("Helvetica").fontSize(7.5).text(`${capacity.toFixed(0)} g`, curX + 4, y + 4.5, { width: invCols[2].w - 8, align: "right" });
        curX += invCols[2].w;

        // Col 4: Stock %
        doc.fillColor("#0F172A").font("Helvetica-Bold").fontSize(7.5).text(`${stockPct}%`, curX + 4, y + 4.5, { width: invCols[3].w - 8, align: "right" });
        curX += invCols[3].w;

        // Col 5: Consumed
        doc.fillColor(consumed > 0 ? "#059669" : "#64748B").font("Helvetica-Bold").fontSize(7.5).text(`${consumed.toFixed(1)} g`, curX + 4, y + 4.5, { width: invCols[4].w - 8, align: "right" });
        curX += invCols[4].w;

        // Col 6: Refilled
        doc.fillColor(refilled > 0 ? "#0284C7" : "#64748B").font("Helvetica-Bold").fontSize(7.5).text(`${refilled.toFixed(1)} g`, curX + 4, y + 4.5, { width: invCols[5].w - 8, align: "right" });
        curX += invCols[5].w;

        // Col 7: Limit
        doc.fillColor("#64748B").font("Helvetica").fontSize(7.5).text(`${limit.toFixed(0)} g`, curX + 4, y + 4.5, { width: invCols[6].w - 8, align: "right" });
        curX += invCols[6].w;

        // Col 8: Status Badge
        const badgeW = invCols[7].w - 14;
        const badgeX = curX + 7;
        doc.roundedRect(badgeX, y + 2.5, badgeW, 11, 3).fill(statusBg);
        doc.fillColor(statusCol).font("Helvetica-Bold").fontSize(6.5).text(statusText, badgeX, y + 4.5, { width: badgeW, align: "center" });

        // Divider
        doc.rect(margin, y + 16, contentWidth, 0.5).fill("#E2E8F0");
        y += 16.5;
      });

      // --- SECTION 2: DETAILED ACTIVITY TIMELINE LOG ---
      y += 14;
      doc.fillColor("#0F172A").font("Helvetica-Bold").fontSize(9.5).text("SECTION 2: DETAILED ACTIVITY TIMELINE LOG (CHRONOLOGICAL)", margin, y);
      y += 14;

      const actCols = [
        { name: "Time (IST)", w: 85, align: "left" },
        { name: "Spice / Material", w: 90, align: "left" },
        { name: "Event", w: 75, align: "center" },
        { name: "Amount", w: 60, align: "right" },
        { name: "Remaining", w: 65, align: "right" },
        { name: "Notes / Context", w: 148.28, align: "left" },
      ];

      function renderActivityHeader(posY: number) {
        doc.rect(margin, posY, contentWidth, 16).fill("#0F172A");
        let hX = margin;
        actCols.forEach(c => {
          doc.fillColor("#FFFFFF").font("Helvetica-Bold").fontSize(7).text(c.name, hX + 4, posY + 4.5, {
            width: c.w - 8,
            align: c.align as any,
          });
          hX += c.w;
        });
        return posY + 16;
      }

      y = renderActivityHeader(y);

      // Reconstruct point-in-time remaining weight for legacy activities missing remainingWeight
      const reconstructedRemaining = new Map<number, number>();
      const materialEventMap: Record<string, Array<{ act: any; idx: number }>> = {};
      activities.forEach((act, idx) => {
        const mat = act.material || act.materialName || "Ingredient";
        if (!materialEventMap[mat]) materialEventMap[mat] = [];
        materialEventMap[mat].push({ act, idx });
      });

      for (const [mat, matEvents] of Object.entries(materialEventMap)) {
        const allHaveRem = matEvents.every(item => item.act.remainingWeight !== undefined && item.act.remainingWeight !== null);
        if (!allHaveRem) {
          const finalW = inventoryMap[mat]?.currentWeight !== undefined ? Number(inventoryMap[mat].currentWeight) : 0;
          let runningW = finalW;
          for (let k = matEvents.length - 1; k >= 0; k--) {
            const { act, idx } = matEvents[k];
            if (act.remainingWeight !== undefined && act.remainingWeight !== null) {
              runningW = Number(act.remainingWeight);
              reconstructedRemaining.set(idx, runningW);
            } else {
              reconstructedRemaining.set(idx, Math.round(runningW * 10) / 10);
              const amt = Number(act.amount || act.weightDelta || 0);
              const type = (act.type || act.eventType || "").toLowerCase();
              if (type === "consumption") {
                runningW += amt;
              } else if (type === "refill") {
                runningW -= amt;
              }
            }
          }
        }
      }

      // Render Activities
      activities.forEach((act, idx) => {
        // Page break check (leave 40 pt for bottom margin)
        if (y + 16 > pageHeight - margin - 30) {
          doc.addPage();
          y = margin + 14;
          // Clean page 2+ running header
          doc.fillColor("#64748B").font("Helvetica-Bold").fontSize(7.5).text(`KitchenOS Appliance Audit — ${deviceName} (${dateLabel})`, margin, y);
          doc.rect(margin, y + 12, contentWidth, 0.5).fill("#CBD5E1");
          y += 20;
          y = renderActivityHeader(y);
        }

        const type = (act.type || act.eventType || "unknown").toLowerCase();
        const material = act.material || act.materialName || "Ingredient";
        const amt = Number(act.amount || act.weightDelta || 0);
        const rem = act.remainingWeight !== undefined && act.remainingWeight !== null
          ? Number(act.remainingWeight)
          : (reconstructedRemaining.get(idx) ?? (inventoryMap[material]?.currentWeight ?? 0));
        const notes = act.notes || act.details || (type === "tare" ? "Scale Zeroed" : type === "refill" ? "Container Refilled" : "Standard Dispense");

        let badgeBg = "#DCFCE7";
        let badgeCol = "#166534";
        let badgeLabel = "CONSUMPTION";

        if (type === "tare") {
          badgeBg = "#F3E8FF";
          badgeCol = "#7C3AED";
          badgeLabel = "TARE";
        } else if (type === "refill") {
          badgeBg = "#E0F2FE";
          badgeCol = "#0284C7";
          badgeLabel = "REFILL";
        } else if (type === "alert") {
          badgeBg = "#FEE2E2";
          badgeCol = "#DC2626";
          badgeLabel = "ALERT";
        }

        const rowBg = idx % 2 === 1 ? "#F8FAFC" : "#FFFFFF";
        doc.rect(margin, y, contentWidth, 15).fill(rowBg);

        curX = margin;
        // Time
        const timeStr = formatIst(Number(act.timestamp || act.rawTimestamp || 0));
        doc.fillColor("#475569").font("Helvetica").fontSize(7).text(timeStr, curX + 4, y + 4, { width: actCols[0].w - 8 });
        curX += actCols[0].w;

        // Spice
        doc.fillColor("#0F172A").font("Helvetica-Bold").fontSize(7.5).text(material, curX + 4, y + 4, { width: actCols[1].w - 8 });
        curX += actCols[1].w;

        // Event Badge
        const bW = 58;
        const bX = curX + (actCols[2].w - bW) / 2;
        doc.roundedRect(bX, y + 2, bW, 11, 3).fill(badgeBg);
        doc.fillColor(badgeCol).font("Helvetica-Bold").fontSize(6).text(badgeLabel, bX, y + 4, { width: bW, align: "center" });
        curX += actCols[2].w;

        // Amount
        const amtStr = amt ? `${amt.toFixed(1)} g` : "0.0 g";
        doc.fillColor(type === "consumption" ? "#059669" : type === "refill" ? "#0284C7" : "#64748B")
          .font("Helvetica-Bold").fontSize(7).text(amtStr, curX + 4, y + 4, { width: actCols[3].w - 8, align: "right" });
        curX += actCols[3].w;

        // Remaining
        doc.fillColor("#334155").font("Helvetica").fontSize(7).text(`${Number(rem).toFixed(1)} g`, curX + 4, y + 4, { width: actCols[4].w - 8, align: "right" });
        curX += actCols[4].w;

        // Notes
        doc.fillColor("#64748B").font("Helvetica").fontSize(6.5).text(notes, curX + 4, y + 4, { width: actCols[5].w - 8, ellipsis: true });

        // Divider
        doc.rect(margin, y + 15, contentWidth, 0.5).fill("#E2E8F0");
        y += 15.5;
      });

      // --- PAGE NUMBERING ON ALL PAGES ---
      const totalPages = doc.bufferedPageRange().count;
      for (let i = 0; i < totalPages; i++) {
        doc.switchToPage(i);
        const oldBottomMargin = doc.page.margins.bottom;
        doc.page.margins.bottom = 0; // Prevent autoPageAdd on footer
        const footY = pageHeight - margin + 6;
        doc.rect(margin, footY - 10, contentWidth, 0.5).fill("#E2E8F0");
        
        doc.fillColor("#94A3B8").font("Helvetica").fontSize(7.5)
          .text("KitchenOS Fleet Platform", margin, footY, { align: "left", lineBreak: false });

        doc.fillColor("#64748B").font("Helvetica-Bold").fontSize(7.5)
          .text(`Page ${i + 1} of ${totalPages}`, margin, footY, { width: contentWidth, align: "right", lineBreak: false });
        doc.page.margins.bottom = oldBottomMargin;
      }

      doc.end();
    } catch (err) {
      reject(err);
    }
  });
}

function formatIst(epochMs: number): string {
  if (!epochMs) return "-";
  const IST_OFFSET_MS = 5.5 * 60 * 60 * 1000;
  const d = new Date(epochMs + IST_OFFSET_MS);
  const hh = String(d.getUTCHours()).padStart(2, "0");
  const mm = String(d.getUTCMinutes()).padStart(2, "0");
  const ss = String(d.getUTCSeconds()).padStart(2, "0");
  return `${hh}:${mm}:${ss}`;
}

