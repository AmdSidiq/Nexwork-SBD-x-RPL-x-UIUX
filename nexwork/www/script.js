// =================================================================
// JAVASCRIPT: State, Komponen UI & Logika Tampilan
// =================================================================
const $ = (s) => document.querySelector(s),
  val = (id) => $("#" + id).value.trim(),
  today = () => new Date().toLocaleDateString("sv-SE");
const IC = {
  home: "M3 11 12 3l9 8M5 10v10h14V10M10 20v-6h4v6",
  clock: "M12 7v5l3 2M21 12a9 9 0 1 1-18 0 9 9 0 0 1 18 0",
  cuti: "M4 6h16v14H4zM4 10h16M8 3v4M16 3v4",
  slip: "M7 3h8l4 4v14H7zM15 3v4h4M10 12h6M10 16h6",
  users:
    "M16 20v-2a4 4 0 0 0-4-4H7a4 4 0 0 0-4 4v2M9.5 10a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7M21 20v-2a4 4 0 0 0-3-3.9M16 3.1a3.5 3.5 0 0 1 0 6.8",
  wallet:
    "M3 7h16a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2zM3 7l2-3h12v3M16 13h3",
  check: "M4 12l5 5L20 6",
  chart: "M4 20V10M10 20V4M16 20v-8M22 20H2",
  user: "M20 21a8 8 0 0 0-16 0M12 12a4 4 0 1 0 0-8 4 4 0 0 0 0 8",
  eye: "M2 12s4-7 10-7 10 7 10 7-4 7-10 7-10-7-10-7M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6",
  menu: "M4 6h16M4 12h16M4 18h16",
  out: "M9 21H5V3h4M16 17l5-5-5-5M21 12H9",
  pin: "M12 21s7-6 7-12a7 7 0 0 0-14 0c0 6 7 12 7 12M12 11a2 2 0 1 0 0-4 2 2 0 0 0 0 4",
};
const ic = (n) =>
  `<svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="${IC[n]}"/></svg>`;
const S = {
  user: null,
  page: "home",
  role: "Karyawan",
  set: {
    tema: "auto",
    geo: false,
    notif: true,
    mask: false,
  },
};
const rp = (n) =>
  S.set.mask ? "Rp ••••••" : "Rp" + Number(n || 0).toLocaleString("id-ID");
const OFF = {
  lat: -5.3646,
  lng: 105.2431,
  r: 300,
};
const D = {
  users: [
    {
      u: "admin",
      p: "admin123",
      role: "Admin HR",
      nip: "1001",
    },
    {
      u: "manajer",
      p: "manajer123",
      role: "Manajer",
      nip: "1002",
    },
    {
      u: "karyawan",
      p: "karyawan123",
      role: "Karyawan",
      nip: "1003",
    },
  ],
  emp: [
    ["1001", "Rina Wulandari", "HR", "Admin HR", 8500000, 1200000],
    [
      "1002",
      "Dimas Prakoso",
      "Teknologi",
      "Manajer Teknologi",
      12000000,
      2000000,
    ],
    [
      "1003",
      "Sari Anggraini",
      "Teknologi",
      "Frontend Developer",
      7500000,
      900000,
    ],
    [
      "1004",
      "Bagas Pratama",
      "Teknologi",
      "Backend Developer",
      7800000,
      900000,
    ],
    ["1005", "Putri Maharani", "Keuangan", "Staf Keuangan", 6800000, 700000],
    ["1006", "Andi Saputra", "HR", "Staf HR", 6500000, 600000],
  ].map((a, i) => ({
    nip: a[0],
    nama: a[1],
    divisi: a[2],
    jabatan: a[3],
    gaji: a[4],
    tunj: a[5],
    status: "aktif",
    masuk: "202" + (2 + (i % 3)) + "-0" + (1 + i) + "-01",
    telp: "08123400" + (10 + i),
    email: a[1].split(" ")[0].toLowerCase() + "@nexwork.id",
  })),
  att: [],
  kor: [],
  pay: [],
  leave: [
    {
      id: 1,
      nip: "1003",
      jenis: "Cuti",
      mulai: "2026-11-02",
      selesai: "2026-11-04",
      alasan: "Acara keluarga",
      st: "menunggu",
    },
    {
      id: 2,
      nip: "1004",
      jenis: "Izin Sakit",
      mulai: "2026-10-20",
      selesai: "2026-10-21",
      alasan: "Demam",
      st: "menunggu",
      file: "surat-dokter.pdf",
    },
  ],
  saldo: {},
};
const DB = {
  save(t, r) {
    /* hubungkan ke backend: fetch('/api/'+t,{method:'POST',body:JSON.stringify(r)}) */
    D[t].push(r);
    return r;
  },
  update(r, o) {
    Object.assign(r, o);
    return r;
  },
};
D.emp.forEach((e) => (D.saldo[e.nip] = 12));
for (let i = 1; i <= 5; i++) {
  const d = new Date();
  d.setDate(d.getDate() - i);
  const t = d.toLocaleDateString("sv-SE");
  D.emp.forEach((e, k) => {
    const l = (i + k) % 4 == 0;
    D.att.push({
      nip: e.nip,
      tgl: t,
      in: l ? "08:32" : "07:55",
      out: "17:05",
      st: l ? "terlambat" : "hadir",
    });
  });
}
const me = () => D.emp.find((e) => e.nip === S.user.nip),
  emp = (n) => D.emp.find((e) => e.nip === n) || {},
  nm = (n) => emp(n).nama || n,
  dv = (n) => emp(n).divisi,
  att = (n, t) => D.att.find((x) => x.nip === n && x.tgl === t);
const days = (a, b) => Math.round((new Date(b) - new Date(a)) / 864e5) + 1,
  mn = (t) => {
    const [h, m] = t.split(":");
    return +h * 60 + +m;
  };
const bd = (s) => `<span class="b ${s.replace(/ /g, "")}">${s}</span>`;
const av = (e, z = 32) =>
  e.foto
    ? `<img class="av" src="${e.foto}" width="${z}" height="${z}" alt="">`
    : `<div class="av" style="width:${z}px;height:${z}px;font-size:${z / 2.6}px">${e.nama
        .split(" ")
        .map((w) => w[0])
        .slice(0, 2)
        .join("")}</div>`;
const toast = (m) => {
  const t = $("#toast");
  t.textContent = m;
  t.className = "show";
  clearTimeout(toast.t);
  toast.t = setTimeout(() => (t.className = ""), 3000);
};
let stream = null;
const stopCam = () => {
  stream && stream.getTracks().forEach((t) => t.stop());
  stream = null;
};
const closeM = () => {
  stopCam();
  $("#modal").innerHTML = "";
};

function modal(title, body, ok, label = "Simpan") {
  $("#modal").innerHTML =
    `<div class="ov"><div class="md" role="dialog" aria-modal="true"><h3>${title}</h3>${body}<div class="row end"><button class="btn ghost" onclick="closeM()">Batal</button><button class="btn" id="mok">${label}</button></div></div></div>`;
  $("#mok").onclick = () => {
    if (ok() !== false) closeM();
  };
}
const go = (p) => {
  S.page = p;
  S.nav = 0;
  S.anim = 1;
  render();
};

function toggleNav() {
  if (innerWidth <= 900) {
    S.nav = !S.nav;
    render();
  } else {
    S.hide = !S.hide;
    $(".side").classList.toggle("hid", S.hide);
  }
}
const tbl = (h, r, msg, c) =>
  `<div class="tw"><table><tr>${h.map((x) => `<th>${x}</th>`).join("")}</tr>${r.join("") || `<tr><td colspan="${h.length}" class="empty">${msg}</td></tr>`}</table></div>`;
const MENU = {
  Karyawan: [
    [
      "Utama",
      [
        ["home", "Beranda", "home"],
        ["presensi", "Presensi", "clock"],
        ["cuti", "Cuti dan izin", "cuti"],
        ["slip", "Slip gaji", "slip"],
      ],
    ],
  ],
  Manajer: [
    [
      "Utama",
      [
        ["home", "Beranda", "home"],
        ["slip", "Slip gaji", "slip"],
      ],
    ],
    [
      "Tim",
      [
        ["appr", "Persetujuan", "check"],
        ["lap", "Laporan", "chart"],
      ],
    ],
  ],
  "Admin HR": [
    [
      "Utama",
      [
        ["home", "Beranda", "home"],
        ["slip", "Slip gaji", "slip"],
      ],
    ],
    [
      "Kelola",
      [
        ["emp", "Data karyawan", "users"],
        ["gaji", "Penggajian", "wallet"],
        ["lap", "Laporan", "chart"],
      ],
    ],
  ],
};

function theme() {
  const t = S.set.tema,
    r = document.documentElement;
  t === "auto" ? r.removeAttribute("data-theme") : (r.dataset.theme = t);
}

function render() {
  theme();
  if (!S.user) {
    $("#app").innerHTML = loginView();
    return;
  }
  const g = MENU[S.user.role],
    fl = g.flatMap((x) => x[1]);
  if (S.page !== "profil" && !fl.find((x) => x[0] === S.page)) S.page = "home";
  const cur = fl.find((x) => x[0] === S.page) || [
      "profil",
      "Profil dan pengaturan",
      "user",
    ],
    e = me();
  $("#app").innerHTML =
    `<div class="app"><aside class="side ${S.nav ? "open" : ""} ${S.hide ? "hid" : ""}"><div class="brand"><div class="logo" style="padding:0;overflow:hidden"><img src="logo.jpg" alt="NEXWORK" style="width:100%;height:100%;object-fit:cover;display:block"></div>NEXWORK<button class="sbt" onclick="toggleNav()" aria-label="Sembunyikan menu">${ic("chevl")}</button></div>${g.map((x) => `<div class="gh">${x[0]}</div>${x[1].map((m) => `<button class="mi ${S.page === m[0] ? "on" : ""}" onclick="go('${m[0]}')">${ic(m[2])}<span>${m[1]}</span>${badge(m[0])}</button>`).join("")}`).join("")}<button class="sc" style="margin-top:auto" onclick="go('profil')">${av(e, 34)}<span><b>${e.nama}</b><small>${S.user.role}</small></span></button></aside><button class="sbo" onclick="toggleNav()" aria-label="Tampilkan menu">${ic("menu")}</button><div class="sh ${S.nav ? "open" : ""}" onclick="S.nav=0;render()"></div><div class="mn"><header class="tb"><div class="tbb"><div class="logo" style="padding:0;overflow:hidden"><img src="logo.jpg" alt="NEXWORK" style="width:100%;height:100%;object-fit:cover;display:block"></div>NEXWORK</div><span class="dt">${new Date().toLocaleDateString("id-ID", { weekday: "long", day: "numeric", month: "long", year: "numeric" })}</span><div class="notif-wrap">${notifBtnHtml()}</div></header><div class="pg ${S.anim ? "enter" : ""}">${PAGES[S.page]()}</div></div></div>${bnav(fl)}`;
  if (S.anim) setTimeout(() => (S.anim = 0));
}

function loginView() {
  const R = [
    ["Karyawan", "user"],
    ["Manajer", "users"],
    ["Admin HR", "wallet"],
  ];
  return `<div class="login"><div class="lh"><div class="brand" style="padding:0"><div class="logo" style="padding:0;overflow:hidden"><img src="logo.jpg" alt="NEXWORK" style="width:100%;height:100%;object-fit:cover;display:block"></div>NEXWORK</div><div><h1>Pusat Informasi & Administrasi Karyawan.</h1><ul><li>${ic("pin")}Presensi dengan lokasi dan foto selfie</li><li>${ic("cuti")}Pengajuan dan persetujuan cuti online</li><li>${ic("slip")}Slip gaji digital setiap periode</li></ul></div><small style="color:#8A95BB">Tulip Developer Teams · Universitas Lampung</small></div>
 <div class="lb"><form onsubmit="event.preventDefault();login()"><h1>Masuk</h1><p class="mu" style="margin:4px 0 8px">Masukkan NIP dan password sesuai dengan role anda.</p>
 <label for="lu">NIP</label><input id="lu" inputmode="numeric" autocomplete="username" required><label for="lp">Password</label><div class="pw"><input id="lp" type="password" autocomplete="current-password" required><button type="button" aria-label="Tampilkan password" aria-pressed="false" onclick="const p=$('#lp');p.type=p.type==='password'?'text':'password';this.setAttribute('aria-pressed',p.type==='text')">${ic("eye")}</button></div><div id="le"></div><button class="btn w" style="margin-top:18px;padding:11px">Masuk</button><div class="hint">Akun terkunci setelah 5 kali gagal.</div></form></div></div>`;
}

function login() {
  const e = (t) => ($("#le").innerHTML = `<div class="err">${t}</div>`),
    a = D.users.find((x) => x.u === val("lu"));
  if (!a) return e(`Username atau password salah.`);
  if (a.lock) return e("Akun terkunci. Hubungi Admin HR untuk membuka kunci.");
  if (a.p !== $("#lp").value) {
    a.gagal = (a.gagal || 0) + 1;
    if (a.gagal >= 5) {
      a.lock = true;
      return e("Akun terkunci setelah 5 kali gagal login.");
    }
    return e(`Password salah. Percobaan ${a.gagal} dari 5.`);
  }
  a.gagal = 0;
  S.user = a;
  S.page = "home";
  S.anim = 1;
  render();
}

function logout() {
  modal(
    "Keluar dari NEXWORK",
    '<p class="mu">Sesi Anda akan diakhiri.</p>',
    () => {
      S.user = null;
      S.nav = 0;
      render();
      toast("Anda sudah keluar");
    },
    "Keluar",
  );
}

const PAGES = {
  home() {
    const u = S.user,
      n = u.nip,
      r = u.role,
      t = today(),
      a = att(n, t),
      h = new Date().getHours(),
      g =
        h < 11
          ? "Selamat pagi"
          : h < 15
            ? "Selamat siang"
            : h < 18
              ? "Selamat sore"
              : "Selamat malam";
    const my = D.att.filter((x) => x.nip === n),
      late = my.filter((x) => x.st === "terlambat").length,
      pct = my.length
        ? Math.round(
            (my.filter((x) => x.st !== "alpha").length / my.length) * 100,
          )
        : 0,
      dDiv0 = dv(n),
      pend =
        r === "Manajer"
          ? D.leave.filter(
              (l) =>
                dv(l.nip) === dDiv0 &&
                l.nip !== n &&
                (l.st === "menunggu" || l.st === "menunggu pembatalan"),
            ).length +
            (D.kor || []).filter(
              (k) => dv(k.nip) === dDiv0 && k.nip !== n && k.st === "menunggu",
            ).length
          : 0;
    const tiles =
      r === "Karyawan"
        ? [
            ["Kehadiran", pct + "%", "dari presensi tercatat"],
            ["Terlambat", late, "kali"],
            ["Sisa cuti", D.saldo[n], "hari tahun ini"],
            [
              "Pengajuan",
              D.leave.filter((l) => l.nip === n && l.st === "menunggu").length,
              "menunggu keputusan",
            ],
          ]
        : [
            [
              "Karyawan aktif",
              D.emp.filter((x) => x.status === "aktif").length,
              "dari " + D.emp.length + " data",
            ],
            [
              "Hadir hari ini",
              D.att.filter((x) => x.tgl === t).length,
              "karyawan",
            ],
            r === "Manajer"
              ? ["Perlu diproses", pend, "pengajuan tim"]
              : ["Sisa cuti", D.saldo[n] || 0, "hari tahun ini"],
            [
              "Gaji " + t.slice(0, 7),
              (
                D.pay.find((p) => p.per === t.slice(0, 7)) || {
                  st: "Belum dihitung",
                }
              ).st,
              "status periode",
            ],
          ];
    const bars = [5, 4, 3, 2, 1, 0].map((i) => {
        const d = new Date();
        d.setDate(d.getDate() - i);
        const k = d.toLocaleDateString("sv-SE"),
          x = att(n, k);
        let v =
          r === "Karyawan"
            ? x && x.in && x.out
              ? (mn(x.out) - mn(x.in)) / 60
              : 0
            : D.att.filter((y) => y.tgl === k).length;
        return {
          l: d.toLocaleDateString("id-ID", {
            weekday: "short",
          }),
          v,
          t: i === 0,
        };
      }),
      mx = Math.max(...bars.map((b) => b.v), 1);
    const act = [
      ...D.leave
        .filter((l) => r !== "Karyawan" || l.nip === n)
        .map((l) => ({
          t: `${nm(l.nip)} · ${l.jenis} ${l.mulai}`,
          s: l.st,
        })),
      ...D.kor
        .filter((k) => r !== "Karyawan" || k.nip === n)
        .map((k) => ({
          t: `${nm(k.nip)} · koreksi presensi ${k.tgl}`,
          s: k.st,
        })),
    ]
      .slice(-5)
      .reverse();
    return `<div class="hd"><h1>${g}, ${me().nama.split(" ")[0]}</h1><p>${r} · ${me().divisi}</p></div>
 ${r === "Karyawan" ? `<div class="card pc"><div><small>Presensi hari ini</small><h2 id="clk">${new Date().toTimeString().slice(0, 8)}</h2><span>${a ? `Masuk ${a.in} · Keluar ${a.out || "belum"} ` + bd(a.st) : "Anda belum check-in hari ini."}</span></div><div><div class="row"><button class="btn" onclick="presensi('in')" ${a ? "disabled" : ""}>Check-in</button><button class="btn alt" onclick="presensi('out')" ${!a || a.out ? "disabled" : ""}>Check-out</button></div><small style="display:block;margin-top:8px">Lokasi dan kamera diminta saat presensi.</small></div></div>` : `<div class="card pc"><div><small>Panel ${r}</small><h2 id="clk">${new Date().toTimeString().slice(0, 8)}</h2><span class="mu">${r === "Manajer" ? `Divisi ${me().divisi} · Monitoring tim & persetujuan` : "Sistem Administrasi HR & Penggajian"}</span></div></div>`}
 <div class="tiles">${tiles.map((x) => `<div class="tile"><small>${x[0]}</small><b>${x[1]}</b><small>${x[2]}</small></div>`).join("")}</div>
 <div class="cols"><div><div class="card"><h3>${r === "Karyawan" ? "Jam kerja 6 hari terakhir" : "Kehadiran 6 hari terakhir"}</h3><div class="bars">${bars.map((b) => `<div class="bar ${b.t ? "t" : ""}"><b style="font-weight:500;color:var(--tx)">${r === "Karyawan" ? b.v.toFixed(1) + "j" : b.v}</b><i style="height:${Math.max((b.v / mx) * 78, 3)}%"></i>${b.l}</div>`).join("")}</div></div>
 <div class="card"><h3>Riwayat presensi terbaru</h3>${tbl(
   ["Tanggal", "Masuk", "Keluar", "Status"],
   my
     .slice(-4)
     .reverse()
     .map(
       (x) =>
         `<tr><td>${x.tgl}</td><td>${x.in || "-"}</td><td>${x.out || "-"}</td><td>${bd(x.st)}</td></tr>`,
     ),
   "Belum ada presensi.",
 )}</div></div>
 <div><div class="card"><h3>Aktivitas terbaru</h3><ul class="ls">${act.map((x) => `<li><span class="dot"></span><div style="flex:1">${x.t}</div>${bd(x.s)}</li>`).join("") || '<li class="mu">Belum ada aktivitas.</li>'}</ul></div>
 <div class="card"><h3>Pengumuman</h3><ul class="ls"><li><span class="dot"></span><div><b>Pembayaran gaji</b><br><small>Gaji periode berjalan dibayarkan setiap tanggal 25.</small></div></li><li><span class="dot"></span><div><b>Presensi baru</b><br><small>Check-in memakai lokasi dan foto selfie. Pastikan izin diaktifkan.</small></div></li><li><span class="dot"></span><div><b>Pengajuan cuti</b><br><small>Ajukan minimal 3 hari kerja sebelum tanggal cuti.</small></div></li></ul></div></div></div>`;
  },

  presensi() {
    const r = S.user.role;
    if (r !== "Karyawan") {
      return `<div class="hd"><h1>Akses Ditolak</h1><p>Fitur presensi hanya dapat diakses oleh Karyawan.</p></div>`;
    }
    const n = S.user.nip,
      L = D.att
        .filter((x) => x.nip === n)
        .sort((a, b) => b.tgl.localeCompare(a.tgl)),
      th = [
        "Tanggal",
        "Masuk",
        "Keluar",
        "Status",
        "Foto masuk",
        "Lokasi masuk",
      ];
    return `<div class="hd"><h1>Presensi</h1><p>Riwayat kehadiran.</p></div><div class="card"><h3>Riwayat presensi</h3>${tbl(
      th,
      L.map(
        (x) =>
          `<tr><td>${x.tgl}</td><td>${x.in || "-"}</td><td>${x.out || "-"}</td><td>${bd(x.st)}</td><td>${x.inFoto ? `<img class="th" src="${x.inFoto}" alt="Selfie">` : "-"}</td><td>${x.inLat ? x.inLat.toFixed(4) + ", " + x.inLng.toFixed(4) : "-"}</td></tr>`,
      ),
      "Belum ada presensi.",
    )}</div>`;
  },

  cuti() {
    const r = S.user.role;
    if (r !== "Karyawan") {
      return `<div class="hd"><h1>Akses Ditolak</h1><p>Fitur pengajuan cuti dan izin hanya dapat diakses oleh Karyawan.</p></div>`;
    }
    const n = S.user.nip,
      L = D.leave.filter((l) => l.nip === n);
    return `<div class="hd"><h1>Cuti dan izin</h1><p>Sisa cuti tahunan Anda ${D.saldo[n]} hari.</p></div><div class="cols"><div class="card"><h3>Formulir pengajuan</h3><form onsubmit="event.preventDefault();ajukan()"><div class="f2"><div><label for="cj">Jenis</label><select id="cj" onchange="$('#cf').style.display=this.value==='Izin Sakit'?'block':'none'"><option>Cuti</option><option>Izin</option><option>Izin Sakit</option></select></div><div></div><div><label for="cm">Tanggal mulai</label><input type="date" id="cm" required></div><div><label for="cs">Tanggal selesai</label><input type="date" id="cs" required></div></div><div id="cf" style="display:none"><label for="cd">Surat keterangan dokter</label><input type="file" id="cd" accept=".pdf,.jpg,.png"></div><label for="ca">Alasan</label><textarea id="ca" rows="3" required></textarea><button class="btn" style="margin-top:16px">Kirim pengajuan</button></form></div>
 <div class="card"><h3>Ketentuan</h3><ul class="ls"><li><span class="dot"></span>Cuti tahunan memotong saldo sesuai jumlah hari.</li><li><span class="dot"></span>Izin sakit wajib melampirkan surat dokter.</li><li><span class="dot"></span>Cuti yang disetujui dapat dibatalkan dengan persetujuan Manajer atau Admin HR.</li></ul></div></div>
 <div class="card"><h3>Status pengajuan</h3>${tbl(
   ["Jenis", "Tanggal", "Alasan", "Status", ""],
   L.map(
     (l) =>
       `<tr><td>${l.jenis}</td><td>${l.mulai} s/d ${l.selesai}</td><td>${l.alasan}${l.tolak ? `<br><small style="color:var(--rt)">Ditolak: ${l.tolak}</small>` : ""}</td><td>${bd(l.st)}</td><td>${l.st === "disetujui" ? `<button class="btn ghost sm" onclick="batalCuti(${l.id})">Ajukan pembatalan</button>` : ""}</td></tr>`,
   ),
   "Belum ada pengajuan. Isi formulir di atas untuk memulai.",
 )}</div>`;
  },

  appr() {
    const r = S.user.role,
      d = dv(S.user.nip);
    if (r !== "Manajer") {
      return `<div class="hd"><h1>Akses Ditolak</h1><p>Fitur persetujuan hanya dapat diakses oleh Manajer.</p></div>`;
    }
    const L = D.leave.filter(
      (l) =>
        dv(l.nip) === d &&
        l.nip !== S.user.nip &&
        (l.st === "menunggu" || l.st === "menunggu pembatalan"),
    );
    return `<div class="hd"><h1>Persetujuan</h1><p>Persetujuan pengajuan cuti dan izin tim ${d}.</p></div>
<div class="card"><h3>Pengajuan Cuti dan Izin Tim</h3>${tbl(
      ["Karyawan", "Jenis", "Tanggal", "Alasan", "Status", ""],
      L.map(
        (l) =>
          `<tr><td>${nm(l.nip)}</td><td>${l.jenis}${l.file ? `<br><small>${l.file}</small>` : ""}</td><td>${l.mulai} s/d ${l.selesai}</td><td>${l.alasan}</td><td>${bd(l.st)}</td><td><button class="btn sm" onclick="putus(${l.id},1)">Setujui</button> <button class="btn ghost sm" onclick="putus(${l.id},0)">Tolak</button></td></tr>`,
      ),
      "Tidak ada pengajuan cuti yang perlu diproses.",
    )}</div>`;
  },

  emp() {
    return `<div class="hd row" style="justify-content:space-between"><div><h1>Data karyawan</h1><p>${D.emp.filter((e) => e.status === "aktif").length} aktif dari ${D.emp.length} data.</p></div><button class="btn" onclick="formEmp()">Tambah karyawan</button></div><div class="card">${tbl(
      [
        "Karyawan",
        "NIP",
        "Divisi",
        "Jabatan",
        "Gaji pokok",
        "Status",
        "Akun",
        "",
      ],
      D.emp.map((e) => {
        const u = D.users.find((x) => x.nip === e.nip);
        return `<tr><td><div class="row" style="flex-wrap:nowrap">${av(e, 28)}${e.nama}</div></td><td>${e.nip}</td><td>${e.divisi}</td><td>${e.jabatan}</td><td>${rp(e.gaji)}</td><td>${bd(e.status)}</td><td>${u ? (u.lock ? bd("terkunci") + ` <button class="btn ghost sm" onclick="buka('${u.u}')">Buka kunci</button>` : bd("aktif")) : "-"}</td><td><button class="btn ghost sm" onclick="formEmp('${e.nip}')">Ubah</button> <button class="btn ghost sm" onclick="resetPw('${e.nip}')">Password</button> ${e.status === "aktif" ? `<button class="btn ghost sm" onclick="nonaktif('${e.nip}')">Nonaktifkan</button>` : ""}</td></tr>`;
      }),
      "Belum ada data.",
    )}</div>`;
  },

  gaji() {
    const per = S.per || today().slice(0, 7),
      P = D.pay.filter((p) => p.per === per),
      isCl = (p) => String(p.st || "").toLowerCase() === "closed",
      cl = P.length && P.every(isCl);
    return `<div class="hd"><h1>Penggajian</h1><p>Hitung, sesuaikan, lalu tutup periode untuk menerbitkan slip gaji.</p></div><div class="card"><div class="row" style="align-items:flex-end"><div><label for="gp" style="margin-top:0">Periode</label><input type="month" id="gp" value="${per}" onchange="S.per=this.value;render()"></div><button class="btn" onclick="hitung()" ${cl ? "disabled" : ""}>Hitung gaji</button><button class="btn ghost" onclick="closing('${per}')" ${!P.length || cl ? "disabled" : ""}>Finalisasi dan closing</button></div></div>
 <div class="card"><h3>Rincian gaji ${per}</h3>${tbl(
   [
     "Karyawan",
     "Gaji pokok",
     "Tunjangan",
     "Potongan",
     "Adjustment",
     "Alasan adjustment",
     "Total",
     "Status",
     "",
   ],
   P.map(
     (p) =>
       `<tr><td>${nm(p.nip)}</td><td>${rp(p.pokok)}</td><td>${rp(p.tunj)}</td><td>${rp(p.pot)}</td><td>${rp(p.adj)}</td><td>${escH(p.ketAdj || "-")}</td><td><b>${rp(p.pokok + p.tunj - p.pot + p.adj)}</b></td><td>${bd(p.st)}</td><td>${!isCl(p) ? `<button class="btn ghost sm" onclick="adj('${p.nip}','${p.per}')">Adjustment</button>` : ""}</td></tr>`,
   ),
   "Pilih periode lalu klik Hitung gaji.",
 )}</div>`;
  },

  slip() {
    const isHR = S.user.role === "Admin HR",
      isCl = (p) => String(p.st || "").toLowerCase() === "closed";
    const L = isHR
      ? D.pay.filter(isCl)
      : D.pay.filter((p) => p.nip === S.user.nip && isCl(p));
    const cols = isHR
      ? [
          "Periode",
          "Karyawan",
          "Gaji pokok",
          "Tunjangan",
          "Potongan",
          "Total diterima",
          "",
        ]
      : [
          "Periode",
          "Gaji pokok",
          "Tunjangan",
          "Potongan",
          "Total diterima",
          "",
        ];
    const rows = L.map((p) =>
      isHR
        ? `<tr><td>${p.per}</td><td>${nm(p.nip)} (${p.nip})</td><td>${rp(p.pokok)}</td><td>${rp(p.tunj)}</td><td>${rp(p.pot - p.adj)}</td><td><b>${rp(p.pokok + p.tunj - p.pot + p.adj)}</b></td><td><button class="btn sm" onclick="unduh('${p.per}','${p.nip}')">Unduh slip</button></td></tr>`
        : `<tr><td>${p.per}</td><td>${rp(p.pokok)}</td><td>${rp(p.tunj)}</td><td>${rp(p.pot - p.adj)}</td><td><b>${rp(p.pokok + p.tunj - p.pot + p.adj)}</b></td><td><button class="btn sm" onclick="unduh('${p.per}','${p.nip}')">Unduh slip</button></td></tr>`,
    );
    return `<div class="hd"><h1>Slip gaji</h1><p>Riwayat slip gaji yang sudah diterbitkan.</p></div><div class="card">${tbl(cols, rows, "Slip gaji belum tersedia. Slip muncul setelah Admin HR menutup penggajian periode tersebut.")}</div>`;
  },

  lap() {
    const f = S.f || {},
      r = S.user.role,
      fd = r === "Manajer" ? dv(S.user.nip) : f.d,
      R = laporan();
    return `<div class="hd"><h1>Laporan presensi</h1><p>${r === "Manajer" ? "Menampilkan divisi " + fd + "." : "Menampilkan seluruh departemen."}</p></div><div class="card"><div class="f2" style="grid-template-columns:repeat(auto-fit,minmax(150px,1fr))"><div><label for="fa" style="margin-top:0">Dari tanggal</label><input type="date" id="fa" value="${f.a || ""}"></div><div><label for="fb" style="margin-top:0">Sampai tanggal</label><input type="date" id="fb" value="${f.b || ""}"></div><div><label for="fd" style="margin-top:0">Divisi</label><select id="fd" ${r === "Manajer" ? "disabled" : ""}><option value="">Semua divisi</option>${[...new Set(D.emp.map((e) => e.divisi))].map((x) => `<option ${x === fd ? "selected" : ""}>${x}</option>`).join("")}</select></div><div><label for="fs" style="margin-top:0">Status</label><select id="fs"><option value="">Semua</option>${["hadir", "terlambat", "alpha"].map((x) => `<option ${x === f.s ? "selected" : ""}>${x}</option>`).join("")}</select></div></div><div class="row end" style="justify-content:flex-start"><button class="btn" onclick="terapkan()">Terapkan filter</button><button class="btn ghost" onclick="ekspor()">Ekspor Excel</button><button class="btn ghost" onclick="print()">Ekspor PDF</button></div></div>
 <div class="card"><h3>${R.length} data ditemukan</h3>${tbl(
   ["Tanggal", "NIP", "Nama", "Divisi", "Masuk", "Keluar", "Status"],
   R.map(
     (x) =>
       `<tr><td>${x.tgl}</td><td>${x.nip}</td><td>${nm(x.nip)}</td><td>${dv(x.nip)}</td><td>${x.in || "-"}</td><td>${x.out || "-"}</td><td>${bd(x.st)}</td></tr>`,
   ),
   "Data tidak ditemukan. Ubah filter lalu coba lagi.",
 )}</div>`;
  },

  profil() {
    const e = me(),
      u = S.user,
      t = S.pt || "profil",
      s = S.set;
    const body =
      t === "profil"
        ? `<dl class="kv"><dt>Nama lengkap</dt><dd>${e.nama}</dd><dt>NIP</dt><dd>${e.nip}</dd><dt>Divisi</dt><dd>${e.divisi}</dd><dt>Jabatan</dt><dd>${e.jabatan}</dd><dt>Tanggal masuk</dt><dd>${e.masuk}</dd><dt>Sisa cuti</dt><dd>${D.saldo[e.nip]} hari</dd><dt>Email</dt><dd>${e.email}</dd><dt>No telepon</dt><dd>${e.telp}</dd></dl><button class="btn ghost" style="margin-top:20px" onclick="editKontak()">Ubah email dan telepon</button>`
        : t === "set"
          ? `<div class="sw" style="margin-top:12px"><p>Notifikasi<small class="mu">Pemberitahuan keputusan cuti dan koreksi.</small></p><input type="checkbox" ${s.notif ? "checked" : ""} onchange="S.set.notif=this.checked;toast('Pengaturan disimpan')" aria-label="Notifikasi"></div><div class="sw"><p>Validasi radius kantor<small class="mu">Tolak presensi di luar ${OFF.r} m dari kantor.</small></p><input type="checkbox" ${s.geo ? "checked" : ""} onchange="S.set.geo=this.checked;toast('Pengaturan disimpan')" aria-label="Validasi radius"></div>`
          : `<div class="sw" style="padding-top:0"><p>Sembunyikan nominal gaji<small class="mu">Nominal ditampilkan sebagai titik di seluruh halaman.</small></p><input type="checkbox" ${s.mask ? "checked" : ""} onchange="S.set.mask=this.checked;render()" aria-label="Sembunyikan nominal"></div><form onsubmit="event.preventDefault();ubahPw()"><h3 style="margin-top:16px">Ubah password</h3><label for="po">Password saat ini</label><input id="po" type="password" required><div class="f2"><div><label for="pn">Password baru</label><input id="pn" type="password" minlength="6" required></div><div><label for="pk2">Ulangi password baru</label><input id="pk2" type="password" required></div></div><button class="btn" style="margin-top:14px">Perbarui password</button></form>`;
    return `<div class="hd"><h1>Profil dan pengaturan</h1><p>Kelola akun, tampilan, dan privasi Anda.</p></div><div class="cols prof-cols" style="grid-template-columns:300px 1fr"><div class="card prof-card"><div class="prof-av-wrap">${av(e, 108)}<label class="prof-av-edit" title="Ganti foto" aria-label="Ganti foto"><input type="file" accept="image/*" hidden onchange="foto(this)"><svg viewBox="0 0 24 24" width="15" height="15" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.121 2.121 0 0 1 3 3L7 19l-4 1 1-4Z"/></svg></label>${e.foto ? '<button type="button" class="prof-av-del" title="Hapus foto" aria-label="Hapus foto" onclick="delFoto()"><svg viewBox="0 0 24 24" width="13" height="13" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><path d="M18 6L6 18M6 6l12 12"/></svg></button>' : ""}</div><h3 class="prof-name">${e.nama}</h3><p class="prof-sub">${e.jabatan}</p><div class="prof-badge">${bd(u.role)}</div><button class="btn danger w prof-logout" onclick="logout()">Keluar</button></div>
 <div class="card"><div class="tabs">${[
   ["profil", "Profil"],
   ["set", "Pengaturan"],
   ["priv", "Privasi dan keamanan"],
 ]
   .map(
     (x) =>
       `<button class="${t === x[0] ? "on" : ""}" onclick="S.pt='${x[0]}';render()">${x[1]}</button>`,
   )
   .join("")}</div>${body}</div></div>`;
  },
};

function foto(i) {
  const f = i.files[0];
  if (!f) return;
  const r = new FileReader();
  r.onload = () => {
    me().foto = r.result;
    toast("Foto profil diperbarui");
    render();
  };
  r.readAsDataURL(f);
}

function editKontak() {
  const e = me();
  modal(
    "Ubah email dan telepon",
    `<label for="pe" style="margin-top:0">Email</label><input id="pe" type="email" value="${e.email}"><label for="pt">No telepon</label><input id="pt" type="tel" value="${e.telp}">`,
    () => {
      const m = val("pe"),
        t = val("pt").replace(/[\s-]/g, "");
      if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(m)) {
        toast("Format email tidak valid.");
        return false;
      }
      if (!/^\+?\d{8,15}$/.test(t)) {
        toast("Nomor telepon harus 8 sampai 15 digit.");
        return false;
      }
      e.email = m;
      e.telp = t;
      toast("Email dan telepon diperbarui");
      render();
    },
    "Simpan perubahan",
  );
}

function ubahPw() {
  const u = S.user;
  if ($("#po").value !== u.p) return toast("Password saat ini salah.");
  if ($("#pn").value !== $("#pk2").value)
    return toast("Konfirmasi password tidak sama.");
  u.p = $("#pn").value;
  toast("Password diperbarui");
  render();
}
setInterval(() => {
  const c = $("#clk");
  if (c) c.textContent = new Date().toTimeString().slice(0, 8);
}, 1000);
const dist = (a, b, c, d) => {
  const R = 6371e3,
    r = (x) => (x * Math.PI) / 180,
    h =
      Math.sin(r(c - a) / 2) ** 2 +
      Math.cos(r(a)) * Math.cos(r(c)) * Math.sin(r(d - b) / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(h));
};

function presensi(t) {
  if (S.user.role !== "Karyawan") {
    return toast("Hanya Karyawan yang dapat melakukan check-in dan check-out.");
  }
  const G = {},
    P = {},
    ik = t === "in";
  modal(
    ik ? "Check-in" : "Check-out",
    `<div class="cam" id="cam"><video id="cv" autoplay playsinline muted hidden></video><span id="cph">Membuka kamera…</span></div><input type="file" id="cf" accept="image/*" capture="user" hidden><ul class="st"><li id="lg">Lokasi: menunggu izin</li><li id="lc">Kamera: menunggu izin</li></ul>`,
    () => {
      if (!G.ok) {
        toast("Lokasi belum terdeteksi. Izinkan akses lokasi lalu coba lagi.");
        return false;
      }
      if (S.set.geo && G.d > OFF.r) {
        toast(`Di luar area kantor (${Math.round(G.d)} m). Presensi ditolak.`);
        return false;
      }
      let f = P.foto;
      const v = $("#cv");
      if (stream && v && v.videoWidth) {
        const c = document.createElement("canvas");
        c.width = 320;
        c.height = 240;
        c.getContext("2d").drawImage(v, 0, 0, 320, 240);
        f = c.toDataURL("image/jpeg", 0.7);
      }
      if (!f) {
        toast("Foto selfie belum tersedia.");
        return false;
      }
      const w = new Date().toTimeString().slice(0, 5),
        n = S.user.nip;
      if (ik) {
        DB.save("att", {
          nip: n,
          tgl: today(),
          in: w,
          out: null,
          st: w > "08:15" ? "terlambat" : "hadir",
          inFoto: f,
          inLat: G.lat,
          inLng: G.lng,
        });
        toast(
          w > "08:15"
            ? "Check-in tersimpan. Status: terlambat"
            : "Check-in tersimpan. Status: hadir",
        );
      } else {
        DB.update(att(n, today()), {
          out: w,
          outFoto: f,
          outLat: G.lat,
          outLng: G.lng,
        });
        toast("Check-out tersimpan");
      }
      render();
    },
    ik ? "Ambil foto dan check-in" : "Ambil foto dan check-out",
  );
  const s = (id, c, x) => {
    const e = $("#" + id);
    if (e) {
      e.className = c;
      e.textContent = x;
    }
  };
  if (!navigator.geolocation) s("lg", "e", "Lokasi: tidak didukung perangkat");
  else
    navigator.geolocation.getCurrentPosition(
      (p) => {
        G.lat = p.coords.latitude;
        G.lng = p.coords.longitude;
        G.d = dist(G.lat, G.lng, OFF.lat, OFF.lng);
        G.ok = 1;
        s(
          "lg",
          "o",
          `Lokasi: terdeteksi (${G.lat.toFixed(4)}, ${G.lng.toFixed(4)})`,
        );
      },
      () =>
        s(
          "lg",
          "e",
          "Lokasi: izin ditolak. Aktifkan lokasi di browser, lalu buka ulang.",
        ),
      {
        enableHighAccuracy: true,
        timeout: 12000,
      },
    );
  const fb = () => {
    s(
      "lc",
      "e",
      "Kamera: tidak tersedia. Unggah foto selfie sebagai gantinya.",
    );
    const c = $("#cph");
    if (!c) return;
    c.innerHTML =
      '<button class="btn ghost sm" style="color:#EDF0F9" type="button" onclick="$(\'#cf\').click()">Unggah foto selfie</button>';
    $("#cf").onchange = (e) => {
      const r = new FileReader();
      r.onload = () => {
        P.foto = r.result;
        $("#cam").insertAdjacentHTML(
          "beforeend",
          `<img src="${r.result}" alt="Selfie">`,
        );
        s("lc", "o", "Kamera: foto dipilih");
      };
      r.readAsDataURL(e.target.files[0]);
    };
  };
  if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) fb();
  else
    navigator.mediaDevices
      .getUserMedia({
        video: {
          facingMode: "user",
        },
      })
      .then((m) => {
        if (!$("#cv")) {
          m.getTracks().forEach((x) => x.stop());
          return;
        }
        stream = m;
        const v = $("#cv");
        v.srcObject = m;
        v.hidden = false;
        $("#cph").hidden = true;
        s("lc", "o", "Kamera: aktif");
      })
      .catch(fb);
}

function koreksi(tgl) {
  if (S.user.role !== "Manajer" && S.user.role !== "Karyawan") {
    return toast(
      "Hanya Manajer dan Karyawan yang dapat mengajukan koreksi presensi.",
    );
  }
  const a = att(S.user.nip, tgl),
    H = (n) =>
      Array.from(
        {
          length: n,
        },
        (_, i) => `<option>${String(i).padStart(2, "0")}</option>`,
      ).join("");
  modal(
    "Koreksi presensi",
    `<div class="rec"><div><small>Tanggal</small><b>${tgl}</b></div><div><small>Masuk tercatat</small><b>${a.in || "-"}</b></div><div><small>Keluar tercatat</small><b>${a.out || "-"}</b></div></div><label>Yang dikoreksi</label><div class="seg" id="kj"><button type="button" class="on" onclick="kSeg(this)">masuk</button><button type="button" onclick="kSeg(this)">keluar</button></div><label>Jam yang benar</label><div class="tp"><select id="kh" onchange="kPrev()" aria-label="Jam">${H(24)}</select><b>:</b><select id="km" onchange="kPrev()" aria-label="Menit">${H(60)}</select></div><div class="chips">${["07:30", "08:00", "08:15", "12:00", "16:30", "17:00", "17:30"].map((x) => `<button type="button" onclick="kSet('${x}')">${x}</button>`).join("")}</div><div class="pv" id="kp"></div><label for="ka">Alasan koreksi</label><textarea id="ka" rows="2" placeholder="Contoh: lupa check-in karena rapat pagi"></textarea>`,
    () => {
      if (!val("ka")) {
        toast("Isi alasan koreksi.");
        return false;
      }
      const jn = $("#kj .on").textContent,
        jam = val("kh") + ":" + val("km"),
        tk = "TKT-" + Math.floor(1000 + Math.random() * 9000);
      DB.save("kor", {
        nip: S.user.nip,
        tgl,
        jenis: jn,
        jam,
        alasan: val("ka"),
        tiket: tk,
        st: "menunggu",
      });
      toast("Koreksi terkirim. Nomor tiket " + tk);
      render();
    },
    "Kirim koreksi",
  );
  kSet(a.in || "08:00");
}

function kSeg(b) {
  document
    .querySelectorAll("#kj button")
    .forEach((x) => x.classList.toggle("on", x === b));
  kPrev();
}

function kSet(v) {
  $("#kh").value = v.slice(0, 2);
  $("#km").value = v.slice(3, 5);
  kPrev();
}

function kPrev() {
  const k = $("#kj .on").textContent,
    j = val("kh") + ":" + val("km");
  let a = null;
  const m = $(".rec").children;
  const rec = m[k === "masuk" ? 1 : 2].querySelector("b").textContent;
  if (rec === "-") {
    $("#kp").textContent =
      `Jam ${k} dikoreksi menjadi ${j}. Belum ada catatan sebelumnya.`;
    return;
  }
  const d = mn(j) - mn(rec);
  $("#kp").textContent =
    `Jam ${k}: ${rec} menjadi ${j} (${d === 0 ? "tidak berubah" : Math.abs(d) + " menit " + (d > 0 ? "lebih lambat" : "lebih awal")}).`;
}

function ajukan() {
  if (S.user.role !== "Karyawan")
    return toast("Hanya Karyawan yang dapat mengajukan cuti dan izin.");
  const n = S.user.nip,
    j = val("cj"),
    m = val("cm"),
    s = val("cs"),
    d = days(m, s);
  if (d < 1) return toast("Tanggal selesai harus setelah tanggal mulai.");
  if (j === "Izin Sakit" && !$("#cd").files.length)
    return toast("Unggah surat keterangan dokter untuk izin sakit.");
  if (j === "Cuti" && d > D.saldo[n])
    return toast("Saldo cuti tidak mencukupi. Pengajuan ditolak.");
  DB.save("leave", {
    id: Date.now(),
    nip: n,
    jenis: j,
    mulai: m,
    selesai: s,
    alasan: val("ca"),
    st: "menunggu",
    file: j === "Izin Sakit" ? $("#cd").files[0].name : "",
  });
  toast("Pengajuan terkirim. Status: menunggu");
  render();
}

function batalCuti(id) {
  modal(
    "Ajukan pembatalan cuti",
    '<p class="mu">Pembatalan perlu disetujui Manajer atau Admin HR. Lanjutkan?</p>',
    () => {
      D.leave.find((l) => l.id === id).st = "menunggu pembatalan";
      toast("Permintaan pembatalan terkirim");
      render();
    },
    "Ajukan",
  );
}

function putus(id, ok) {
  const l = D.leave.find((x) => x.id === id),
    bt = l.st === "menunggu pembatalan",
    d = days(l.mulai, l.selesai);
  if (ok) {
    if (bt) {
      l.st = "dibatalkan";
      if (l.jenis === "Cuti") D.saldo[l.nip] += d;
    } else {
      l.st = "disetujui";
      if (l.jenis === "Cuti") D.saldo[l.nip] -= d;
    }
    toast("Disetujui. Notifikasi dikirim ke " + nm(l.nip));
    render();
  } else
    modal(
      "Tolak pengajuan",
      '<label for="tl" style="margin-top:0">Alasan penolakan</label><textarea id="tl" rows="2"></textarea>',
      () => {
        if (!val("tl")) {
          toast("Isi alasan penolakan.");
          return false;
        }
        l.st = bt ? "disetujui" : "ditolak";
        l.tolak = val("tl");
        toast("Ditolak. Notifikasi dikirim.");
        render();
      },
      "Tolak",
    );
}

function putusKor(id, ok) {
  const k = (D.kor || []).find((x) => x.id === id);
  if (!k) return;
  if (ok) {
    k.st = "disetujui";
    const a = att(k.nip, k.tgl);
    if (a) {
      if (k.jenis === "masuk") {
        a.in = k.jam;
        if (mn(k.jam) > mn("08:15")) a.st = "terlambat";
        else a.st = "hadir";
      } else {
        a.out = k.jam;
      }
    }
    toast("Koreksi presensi disetujui. Jam presensi telah diperbarui.");
  } else {
    k.st = "ditolak";
    toast("Pengajuan koreksi presensi ditolak.");
  }
  render();
}

function formEmp(nip) {
  const e = nip
    ? emp(nip)
    : {
        nip: "",
        nama: "",
        divisi: "",
        jabatan: "",
        gaji: "",
        tunj: "",
      };
  modal(
    nip ? "Ubah karyawan" : "Tambah karyawan",
    `<div class="f2"><div><label for="en">NIP</label><input id="en" value="${e.nip}" ${nip ? "disabled" : ""}></div><div><label for="em">Nama lengkap</label><input id="em" value="${e.nama}"></div><div><label for="ed">Divisi</label><input id="ed" value="${e.divisi}"></div><div><label for="ej">Jabatan</label><input id="ej" value="${e.jabatan}"></div><div><label for="eg">Gaji pokok</label><input type="number" id="eg" value="${e.gaji}"></div><div><label for="et">Tunjangan</label><input type="number" id="et" value="${e.tunj}"></div></div>`,
    () => {
      if (!val("en") || !val("em") || !val("ed") || !val("eg")) {
        toast("Data tidak valid. Lengkapi semua kolom.");
        return false;
      }
      if (!nip && D.emp.some((x) => x.nip === val("en"))) {
        toast("NIP sudah terdaftar.");
        return false;
      }
      const o = nip
        ? e
        : {
            nip: val("en"),
            status: "aktif",
            masuk: today(),
            telp: "-",
            email: "-",
          };
      Object.assign(o, {
        nama: val("em"),
        divisi: val("ed"),
        jabatan: val("ej"),
        gaji: +val("eg"),
        tunj: +val("et") || 0,
      });
      if (!nip) {
        D.emp.push(o);
        D.saldo[o.nip] = 12;
      }
      toast("Data karyawan disimpan");
      render();
    },
  );
}

function nonaktif(n) {
  modal(
    "Nonaktifkan karyawan",
    `<p class="mu">Nonaktifkan ${nm(n)}? Data tetap tersimpan sebagai arsip.</p>`,
    () => {
      emp(n).status = "nonaktif";
      toast("Karyawan dinonaktifkan");
      render();
    },
    "Nonaktifkan",
  );
}

function resetPw(n) {
  modal(
    "Atur password",
    `<p class="mu">${nm(n)} (NIP ${n})</p><label for="rpw" style="margin-top:0">Password baru (min. 6 karakter)</label><input id="rpw" type="text" autocomplete="new-password">`,
    () => {
      const v = $("#rpw").value;
      if (v.length < 6) {
        toast("Password minimal 6 karakter.");
        return false;
      }
      act(
        "reset_pw",
        {
          nip: n,
          password: v,
        },
        "Password diperbarui",
      );
    },
    "Simpan password",
  );
}

function delFoto() {
  act("foto_hapus", {}, "Foto dihapus");
}

function buka(u) {
  const a = D.users.find((x) => x.u === u);
  a.lock = false;
  a.gagal = 0;
  toast("Kunci akun dibuka");
  render();
}

function hitung() {
  const per = val("gp");
  S.per = per;
  D.pay = D.pay.filter((p) => p.per !== per);
  D.emp
    .filter((e) => e.status === "aktif")
    .forEach((e) => {
      const l = D.att.filter(
        (a) => a.nip === e.nip && a.st === "terlambat",
      ).length;
      D.pay.push({
        nip: e.nip,
        per,
        pokok: e.gaji,
        tunj: e.tunj,
        pot: l * 25000,
        adj: 0,
        st: "draft",
      });
    });
  toast("Gaji dihitung. Periksa lalu sesuaikan jika perlu.");
  render();
}

function adj(n, per) {
  modal(
    "Tambah adjustment",
    `<p class="mu">${nm(n)} · ${per}</p><label for="aj">Nominal (negatif untuk pengurangan)</label><input type="number" id="aj" value="0">`,
    () => {
      D.pay.find((p) => p.nip === n && p.per === per).adj = +val("aj") || 0;
      toast("Adjustment disimpan");
      render();
    },
  );
}

function closing(p) {
  const per =
    p ||
    S.per ||
    (document.getElementById("gp") ? val("gp") : "") ||
    today().slice(0, 7);
  S.per = per;
  modal(
    "Finalisasi dan closing",
    `<p class="mu">Periode <b>${per}</b> akan dikunci dan slip gaji diterbitkan untuk seluruh karyawan. Tindakan ini tidak dapat dibatalkan.</p>`,
    () => {
      D.pay.filter((p) => p.per === per).forEach((p) => (p.st = "Closed"));
      toast("Closing payroll berhasil. Slip gaji tersedia.");
      render();
    },
    "Tutup periode",
  );
}

function unduh(per, nip) {
  const targetNip = nip || S.user.nip;
  const p = D.pay.find((x) => x.nip === targetNip && x.per === per);
  if (!p) return toast("Data slip gaji tidak ditemukan.");
  const e = emp(targetNip) || me(),
    f = (n) => "Rp" + Number(n).toLocaleString("id-ID");
  const t = `========================================\n           SLIP GAJI NEXWORK            \n========================================\nPeriode        : ${per}\nNama Karyawan  : ${e.nama || targetNip}\nNIP            : ${targetNip}\nDivisi         : ${e.divisi || "-"}\nJabatan        : ${e.jabatan || "-"}\n----------------------------------------\nRincian Penghasilan:\n- Gaji Pokok   : ${f(p.pokok)}\n- Tunjangan    : ${f(p.tunj)}\n----------------------------------------\nPotongan & Penyesuaian:\n- Potongan     : ${f(p.pot)}\n- Adjustment   : ${f(p.adj)}\n----------------------------------------\nTOTAL DITERIMA : ${f(p.pokok + p.tunj - p.pot + p.adj)}\n========================================\nStatus         : RESMI / CLOSED\nTanggal Cetak  : ${new Date().toLocaleDateString("id-ID", { day: "numeric", month: "long", year: "numeric" })}\n`;
  const a = document.createElement("a");
  a.href = URL.createObjectURL(
    new Blob([t], { type: "text/plain;charset=utf-8" }),
  );
  a.download = `slip-${targetNip}-${per}.txt`;
  a.click();
  toast("Slip gaji diunduh");
}

function laporan() {
  const f = S.f || {},
    fd = S.user.role === "Manajer" ? dv(S.user.nip) : f.d;
  return D.att
    .filter(
      (x) =>
        (!f.a || x.tgl >= f.a) &&
        (!f.b || x.tgl <= f.b) &&
        (!fd || dv(x.nip) === fd) &&
        (!f.s || x.st === f.s),
    )
    .sort((a, b) => b.tgl.localeCompare(a.tgl));
}

function terapkan() {
  S.f = {
    a: val("fa"),
    b: val("fb"),
    d: val("fd"),
    s: val("fs"),
  };
  render();
}

function ekspor() {
  const R = laporan();
  if (!R.length) return toast("Tidak ada data untuk diekspor.");
  const c =
    "Tanggal,NIP,Nama,Divisi,Masuk,Keluar,Status\n" +
    R.map((x) =>
      [x.tgl, x.nip, nm(x.nip), dv(x.nip), x.in || "", x.out || "", x.st].join(
        ",",
      ),
    ).join("\n");
  const a = document.createElement("a");
  a.href = URL.createObjectURL(
    new Blob([c], {
      type: "text/csv",
    }),
  );
  a.download = "laporan-presensi.csv";
  a.click();
  toast("Laporan diekspor");
}
document.addEventListener("click", (e) => {
  const b = e.target.closest(".btn");
  if (!b || b.disabled) return;
  const r = b.getBoundingClientRect(),
    s = document.createElement("span"),
    z = Math.max(r.width, r.height) * 2;
  s.className = "rp";
  s.style.cssText = `width:${z}px;height:${z}px;left:${e.clientX - r.left - z / 2}px;top:${e.clientY - r.top - z / 2}px`;
  b.appendChild(s);
  setTimeout(() => s.remove(), 600);
});
render();

// =================================================================
// JAVASCRIPT: Integrasi Database & API Backend (MySQL / api.php)
// =================================================================
/* ===== Lapisan database: semua data diambil dan disimpan lewat api.php (MySQL) ===== */
const api = async (a, b, f) => {
  let j;
  try {
    const r = await fetch("api.php?a=" + a, {
      method: "POST",
      headers: f
        ? {}
        : {
            "Content-Type": "application/json",
          },
      body: f || JSON.stringify(b || {}),
      credentials: "same-origin",
    });
    j = await r.json();
    if (r.status === 401 && a !== "login" && S.user) {
      S.user = null;
      render();
    }
  } catch (e) {
    j = {
      ok: false,
      pesan: "Server tidak merespons. Pastikan container berjalan.",
    };
  }
  return j;
};
async function sync() {
  const j = await api("data");
  if (!j.ok) {
    S.lastErr = j.pesan || "Gagal memuat data.";
    return false;
  }
  Object.assign(D, j.d);
  S.user = j.user;
  return true;
}
async function act(a, b, msg) {
  const r = await api(a, b);
  if (!r.ok) {
    toast(r.pesan || "Gagal menyimpan. Coba lagi.");
    await sync();
    render();
    return false;
  }
  await sync();
  await loadNotif();
  if (msg) toast(msg);
  render();
  return true;
}
DB.save = (t, r) => {
  if (t === "att")
    act("checkin", {
      foto: r.inFoto,
      lokasi: r.inLat + "," + r.inLng,
    });
  else if (t === "kor") act("koreksi", r);
  else if (t === "leave") {
    const f = new FormData();
    ["jenis", "mulai", "selesai", "alasan"].forEach((k) => f.append(k, r[k]));
    const el = $("#cd");
    if (r.jenis === "Izin Sakit" && el && el.files[0])
      f.append("file", el.files[0]);
    api("ajukan", 0, f).then(async (x) => {
      if (!x.ok) toast(x.pesan);
      await sync();
      await loadNotif();
      render();
    });
  }
  return r;
};
DB.update = (r, o) => {
  act("checkout", {});
  return r;
};
async function login() {
  const e = (t) => ($("#le").innerHTML = `<div class="err">${t}</div>`);
  const j = await api("login", {
    nip: val("lu"),
    password: $("#lp").value,
  });
  if (!j.ok) return e(j.pesan);
  if (!(await sync())) return e(S.lastErr || "Gagal memuat data dari server.");
  await loadNotif();
  startNotifStream();
  S.page = "home";
  S.anim = 1;
  render();
}

function logout() {
  modal(
    "Keluar dari NEXWORK",
    '<p class="mu">Sesi Anda akan diakhiri.</p>',
    () => {
      stopNotifStream();
      S.notifList = [];
      S.notifOpen = false;
      S.notifLastId = 0;
      api("logout").then(() => {
        S.user = null;
        S.nav = 0;
        render();
        toast("Anda sudah keluar");
      });
    },
    "Keluar",
  );
}

function batalCuti(id) {
  modal(
    "Ajukan pembatalan cuti",
    '<p class="mu">Pembatalan perlu disetujui Manajer atau Admin HR. Lanjutkan?</p>',
    () => {
      act(
        "batal",
        {
          id,
        },
        "Permintaan pembatalan terkirim",
      );
    },
    "Ajukan",
  );
}

function putus(id, ok) {
  if (ok)
    return act(
      "putus",
      {
        id,
        ok: 1,
      },
      "Disetujui. Saldo dan status diperbarui.",
    );
  modal(
    "Tolak pengajuan",
    '<label for="tl" style="margin-top:0">Alasan penolakan</label><textarea id="tl" rows="2"></textarea>',
    () => {
      if (!val("tl")) {
        toast("Isi alasan penolakan.");
        return false;
      }
      act(
        "putus",
        {
          id,
          ok: 0,
          alasan: val("tl"),
        },
        "Ditolak.",
      );
    },
    "Tolak",
  );
}

function putusKor(id, ok) {
  if (ok)
    return act(
      "putus_koreksi",
      {
        id,
        ok: 1,
      },
      "Koreksi presensi disetujui. Jam presensi diperbarui.",
    );
  act(
    "putus_koreksi",
    {
      id,
      ok: 0,
    },
    "Pengajuan koreksi presensi ditolak.",
  );
}

function formEmp(nip) {
  const e = nip
    ? emp(nip)
    : {
        nip: "",
        nama: "",
        divisi: "",
        jabatan: "",
        gaji: "",
        tunj: "",
      };
  modal(
    nip ? "Ubah karyawan" : "Tambah karyawan",
    `<div class="f2"><div><label for="en">NIP</label><input id="en" value="${e.nip}" ${nip ? "disabled" : ""}></div><div><label for="em">Nama lengkap</label><input id="em" value="${e.nama}"></div><div><label for="ed">Divisi</label><input id="ed" value="${e.divisi}"></div><div><label for="ej">Jabatan</label><input id="ej" value="${e.jabatan}"></div><div><label for="eg">Gaji pokok</label><input type="number" id="eg" value="${e.gaji}"></div><div><label for="et">Tunjangan</label><input type="number" id="et" value="${e.tunj}"></div></div><label for="ee">Email (opsional)</label><input id="ee" type="email" value="${e.email || ""}">${nip ? "" : '<label for="pwn">Password awal (min. 6 karakter)</label><input id="pwn" type="text" autocomplete="new-password"><p class="mu" style="margin:10px 0 0">Karyawan login dengan NIP dan password ini, lalu bisa menggantinya sendiri di Profil.</p>'}`,
    () => {
      if (!val("en") || !val("em") || !val("ed") || !val("eg")) {
        toast("Data tidak valid. Lengkapi semua kolom.");
        return false;
      }
      if (!nip && $("#pwn").value.length < 6) {
        toast("Password awal minimal 6 karakter.");
        return false;
      }
      act(
        "emp_save",
        {
          baru: !nip,
          password: nip ? "" : $("#pwn").value,
          email: val("ee"),
          nip: val("en"),
          nama: val("em"),
          divisi: val("ed"),
          jabatan: val("ej"),
          gaji: +val("eg"),
          tunj: +val("et") || 0,
        },
        "Data karyawan disimpan",
      );
    },
  );
}

function nonaktif(n) {
  modal(
    "Nonaktifkan karyawan",
    `<p class="mu">Nonaktifkan ${nm(n)}? Data tetap tersimpan dan akun login dikunci.</p>`,
    () => {
      act(
        "emp_off",
        {
          nip: n,
        },
        "Karyawan dinonaktifkan",
      );
    },
    "Nonaktifkan",
  );
}

function buka(u) {
  act(
    "unlock",
    {
      u,
    },
    "Kunci akun dibuka",
  );
}

function hitung() {
  const per =
    (document.getElementById("gp") ? val("gp") : "") ||
    S.per ||
    today().slice(0, 7);
  S.per = per;
  act(
    "hitung",
    {
      per,
    },
    "Gaji dihitung. Periksa lalu sesuaikan jika perlu.",
  );
}

function adj(n, per) {
  const cur = D.pay.find((p) => p.nip === n && p.per === per) || {};
  modal(
    "Tambah adjustment",
    `<p class="mu">${nm(n)} · ${per}</p><label for="aj">Nominal (negatif untuk pengurangan)</label><input type="number" id="aj" value="${cur.adj || 0}"><label for="ak">Alasan adjustment</label><input id="ak" maxlength="100" placeholder="Contoh: Bonus lembur / potongan kasbon" value="${escH(cur.ketAdj || "")}">`,
    () => {
      const nom = +val("aj") || 0,
        ket = val("ak");
      if (nom !== 0 && !ket) {
        toast("Alasan adjustment wajib diisi.");
        return false;
      }
      act(
        "adj",
        {
          nip: n,
          per,
          adj: nom,
          ket,
        },
        "Adjustment disimpan",
      );
    },
  );
}

function closing(p) {
  const per =
    p ||
    S.per ||
    (document.getElementById("gp") ? val("gp") : "") ||
    today().slice(0, 7);
  S.per = per;
  modal(
    "Finalisasi dan closing",
    `<p class="mu">Periode <b>${per}</b> akan dikunci dan slip gaji diterbitkan untuk seluruh karyawan. Tindakan ini tidak dapat dibatalkan.</p>`,
    () => {
      act(
        "closing",
        {
          per,
        },
        "Closing payroll berhasil. Slip gaji tersedia.",
      );
    },
    "Tutup periode",
  );
}

function foto(i) {
  const f = i.files[0];
  if (!f) return;
  const im = new Image();
  im.onload = () => {
    const c = document.createElement("canvas"),
      s = Math.min(1, 320 / Math.max(im.width, im.height));
    c.width = im.width * s;
    c.height = im.height * s;
    c.getContext("2d").drawImage(im, 0, 0, c.width, c.height);
    act(
      "foto",
      {
        data: c.toDataURL("image/jpeg", 0.8),
      },
      "Foto profil diperbarui",
    );
  };
  im.src = URL.createObjectURL(f);
}

function editKontak() {
  const e = me();
  modal(
    "Ubah email dan telepon",
    `<label for="pe" style="margin-top:0">Email</label><input id="pe" type="email" value="${e.email || ""}"><label for="pt">No telepon</label><input id="pt" type="tel" value="${e.telp || ""}">`,
    () => {
      const m = val("pe"),
        t = val("pt").replace(/[\s-]/g, "");
      if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(m)) {
        toast("Format email tidak valid.");
        return false;
      }
      if (!/^\+?\d{8,15}$/.test(t)) {
        toast("Nomor telepon harus 8 sampai 15 digit.");
        return false;
      }
      act(
        "kontak",
        {
          email: m,
          telp: t,
        },
        "Email dan telepon diperbarui",
      );
    },
    "Simpan perubahan",
  );
}
async function ubahPw() {
  if ($("#pn").value !== $("#pk2").value)
    return toast("Konfirmasi password tidak sama.");
  const r = await api("password", {
    old: $("#po").value,
    new: $("#pn").value,
  });
  toast(r.ok ? "Password diperbarui" : r.pesan);
  if (r.ok) render();
}

function bnav(fl) {
  const k = {
      Manajer: ["home", "slip", "appr", "lap"],
      "Admin HR": ["home", "emp", "gaji", "lap"],
    }[S.user.role],
    m = k ? k.map((x) => fl.find((y) => y[0] === x)) : fl;
  return `<nav class="bn" aria-label="Navigasi utama">${m.map((x) => `<button class="${S.page === x[0] ? "on" : ""}" onclick="go('${x[0]}')">${ic(x[2])}<span>${x[1].split(" ")[0]}</span></button>`).join("")}${k ? `<button onclick="S.nav=1;render()">${ic("menu")}<span>Lainnya</span></button>` : ""}</nav>`;
}

function labelTables() {
  document.querySelectorAll("table").forEach((t) => {
    const h = [...t.querySelectorAll("th")].map((x) => x.textContent);
    t.querySelectorAll("tr").forEach((r) =>
      [...r.children].forEach((c, i) => {
        if (c.tagName === "TD" && h[i] && !c.classList.contains("empty"))
          c.dataset.l = h[i];
      }),
    );
  });
}
const _render = render;
render = function () {
  _render();
  labelTables();
};
IC.down = "M6 9l6 6 6-6";
IC.chevl = "M15 18l-6-6 6-6";
IC.up = "M6 15l6-6 6 6";

function badge(k) {
  if (k !== "appr") return "";
  const r = S.user.role,
    d = dv(S.user.nip);
  if (r !== "Manajer") return "";
  const n = D.leave.filter(
    (l) =>
      dv(l.nip) === d &&
      l.nip !== S.user.nip &&
      (l.st === "menunggu" || l.st === "menunggu pembatalan"),
  ).length;
  return n ? `<i class="nb">${n}</i>` : "";
}

function bnav(fl) {
  return `<nav class="bn" aria-label="Navigasi utama"><div class="bs">${fl.map((x) => `<button class="${S.page === x[0] ? "on" : ""}" onclick="go('${x[0]}')">${ic(x[2])}<span>${x[1].split(" ")[0]}</span>${badge(x[0])}</button>`).join("")}</div></nav>`;
}

function countUp() {
  document.querySelectorAll("[data-n]").forEach((e) => {
    const t = +e.dataset.n,
      s = performance.now();
    (function f(n) {
      const p = Math.min(1, (n - s) / 800);
      e.textContent = Math.round(t * (1 - Math.pow(1 - p, 3)));
      if (p < 1) requestAnimationFrame(f);
    })(s);
  });
}
const _r2 = render;
render = function () {
  _r2();
  countUp();
  const o = document.querySelector(".bn .on");
  if (o && o.scrollIntoView)
    o.scrollIntoView({
      inline: "center",
      block: "nearest",
    });
};
PAGES.home = function () {
  const u = S.user,
    n = u.nip,
    r = u.role,
    t = today(),
    a = att(n, t),
    h = new Date().getHours(),
    g =
      h < 11
        ? "Selamat pagi"
        : h < 15
          ? "Selamat siang"
          : h < 18
            ? "Selamat sore"
            : "Selamat malam",
    e = me();
  const my = D.att.filter((x) => x.nip === n),
    late = my.filter((x) => x.st === "terlambat").length,
    pct = my.length
      ? Math.round(
          (my.filter((x) => x.st !== "alpha").length / my.length) * 100,
        )
      : 0,
    dDiv = dv(n),
    pend =
      r === "Manajer"
        ? D.leave.filter(
            (l) =>
              dv(l.nip) === dDiv &&
              l.nip !== n &&
              (l.st === "menunggu" || l.st === "menunggu pembatalan"),
          ).length
        : 0;
  const teamEmp = D.emp.filter(
      (x) => x.status === "aktif" && x.divisi === dDiv && x.nip !== n,
    ).length,
    teamHadir = D.att.filter(
      (x) => x.tgl === t && dv(x.nip) === dDiv && x.nip !== n,
    ).length,
    teamPct = teamEmp ? Math.round((teamHadir / teamEmp) * 100) : 0,
    totEmp = D.emp.filter((x) => x.status === "aktif").length,
    hadirToday = D.att.filter((x) => x.tgl === t).length,
    compPct = totEmp ? Math.round((hadirToday / totEmp) * 100) : 0;
  const T =
    r === "Karyawan"
      ? [
          ["check", "Kehadiran", pct, "%", "dari presensi tercatat"],
          ["clock", "Terlambat", late, "", "kali"],
          ["cuti", "Sisa cuti", D.saldo[n] || 0, "", "hari tahun ini"],
          [
            "slip",
            "Pengajuan",
            D.leave.filter((l) => l.nip === n && l.st === "menunggu").length,
            "",
            "menunggu keputusan",
          ],
        ]
      : r === "Manajer"
        ? [
            ["users", "Anggota tim", teamEmp, "", "karyawan divisi " + dDiv],
            [
              "check",
              "Hadir hari ini",
              teamHadir,
              "",
              "dari " + teamEmp + " karyawan tim",
            ],
            ["cuti", "Perlu diproses", pend, "", "pengajuan tim"],
            [
              "wallet",
              "Gaji " + t.slice(0, 7),
              (
                D.pay.find((p) => p.per === t.slice(0, 7)) || {
                  st: "Belum dihitung",
                }
              ).st,
              "",
              "status periode",
            ],
          ]
        : [
            [
              "users",
              "Karyawan aktif",
              totEmp,
              "",
              "dari " + D.emp.length + " data",
            ],
            ["check", "Hadir hari ini", hadirToday, "", "karyawan tercatat"],
            [
              "cuti",
              "Total pengajuan",
              D.leave.length,
              "",
              "pengajuan cuti & izin",
            ],
            [
              "wallet",
              "Gaji " + t.slice(0, 7),
              (
                D.pay.find((p) => p.per === t.slice(0, 7)) || {
                  st: "Belum dihitung",
                }
              ).st,
              "",
              "status periode",
            ],
          ];
  const Q = {
    Karyawan: [
      ["cuti", "Ajukan cuti", "cuti"],
      ["slip", "Slip gaji", "slip"],
      ["presensi", "Riwayat presensi", "clock"],
      ["profil", "Profil saya", "user"],
    ],
    Manajer: [
      ["appr", "Persetujuan", "check"],
      ["lap", "Laporan tim", "chart"],
      ["slip", "Slip gaji", "slip"],
      ["profil", "Profil saya", "user"],
    ],
    "Admin HR": [
      ["emp", "Data karyawan", "users"],
      ["gaji", "Penggajian", "wallet"],
      ["lap", "Laporan", "chart"],
      ["profil", "Profil saya", "user"],
    ],
  }[r];
  const bars = [5, 4, 3, 2, 1, 0].map((i) => {
      const d = new Date();
      d.setDate(d.getDate() - i);
      const k = d.toLocaleDateString("sv-SE"),
        x = att(n, k);
      let v =
        r === "Karyawan"
          ? x && x.in && x.out
            ? (mn(x.out) - mn(x.in)) / 60
            : 0
          : D.att.filter((y) => y.tgl === k).length;
      return {
        l: d.toLocaleDateString("id-ID", {
          weekday: "short",
        }),
        v,
        t: i === 0,
      };
    }),
    mx = Math.max(...bars.map((b) => b.v), 1);
  const act = D.leave
    .filter((l) => r !== "Karyawan" || l.nip === n)
    .map((l) => ({
      t: `${nm(l.nip)} · ${l.jenis} ${l.mulai}`,
      s: l.st,
    }))
    .slice(0, 5);

  let heroContent = "";
  if (r === "Karyawan") {
    heroContent = `<div class="hero2"><div><span class="chip">${r} · ${e.divisi}</span><h1>${g}, ${e.nama.split(" ")[0]}</h1><p class="hp">${new Date().toLocaleDateString("id-ID", { weekday: "long", day: "numeric", month: "long", year: "numeric" })}</p><div class="hc" id="clk">${new Date().toTimeString().slice(0, 8)}</div><p class="hp">${a ? `Masuk ${a.in} · Keluar ${a.out || "belum"} ` + bd(a.st) : "Anda belum check-in hari ini."}</p></div>
 <div class="rt2"><svg viewBox="0 0 80 80" width="100" height="100" aria-label="Kehadiran ${pct}%"><circle cx="40" cy="40" r="34" fill="none" stroke="rgba(255,255,255,.2)" stroke-width="8"/><circle class="rg" cx="40" cy="40" r="34" fill="none" stroke="#A6B3E0" stroke-width="8" stroke-linecap="round" stroke-dasharray="213.6" stroke-dashoffset="${213.6 * (1 - pct / 100)}" transform="rotate(-90 40 40)"/><text x="40" y="45" text-anchor="middle" fill="#fff" font-size="16" font-weight="600">${pct}%</text></svg><div class="hbw"><button class="btn" onclick="presensi('in')" ${a ? "disabled" : ""}>Check-in</button><button class="btn" onclick="presensi('out')" ${!a || a.out ? "disabled" : ""}>Check-out</button></div></div></div>`;
  } else if (r === "Manajer") {
    heroContent = `<div class="hero2"><div><span class="chip">${r} · Divisi ${e.divisi}</span><h1>${g}, ${e.nama.split(" ")[0]}</h1><p class="hp">${new Date().toLocaleDateString("id-ID", { weekday: "long", day: "numeric", month: "long", year: "numeric" })}</p><div class="hc" id="clk">${new Date().toTimeString().slice(0, 8)}</div><p class="hp">Panel Manajemen Tim & Persetujuan Divisi ${e.divisi}</p></div></div>`;
  } else {
    heroContent = `<div class="hero2"><div><span class="chip">${r} · Kelola Karyawan & Payroll</span><h1>${g}, ${e.nama.split(" ")[0]}</h1><p class="hp">${new Date().toLocaleDateString("id-ID", { weekday: "long", day: "numeric", month: "long", year: "numeric" })}</p><div class="hc" id="clk">${new Date().toTimeString().slice(0, 8)}</div><p class="hp">Pusat Administrasi Kepegawaian & Penggajian NEXWORK</p></div></div>`;
  }

  const chartTitle =
    r === "Karyawan"
      ? "Jam kerja 6 hari terakhir"
      : r === "Manajer"
        ? "Kehadiran tim 6 hari terakhir"
        : "Kehadiran kantor 6 hari terakhir";

  return `${heroContent}
 <div class="qa">${Q.map((x) => `<button onclick="go('${x[0]}')"><b>${ic(x[2])}</b>${x[1]}${badge(x[0])}</button>`).join("")}</div>
 <div class="tiles">${T.map((x) => `<div class="tile"><div class="ti">${ic(x[0])}</div><div><small>${x[1]}</small><b>${typeof x[2] === "number" ? `<span data-n="${x[2]}">${x[2]}</span>${x[3]}` : x[2]}</b><small>${x[4]}</small></div></div>`).join("")}</div>
 <div class="cols"><div><div class="card"><h3>${chartTitle}</h3><div class="bars">${bars.map((b) => `<div class="bar ${b.t ? "t" : ""}"><b style="font-weight:500;color:var(--tx)">${r === "Karyawan" ? b.v.toFixed(1) + "j" : b.v}</b><i style="height:${Math.max((b.v / mx) * 78, 3)}%"></i>${b.l}</div>`).join("")}</div></div></div>
 <div><div class="card"><h3>Aktivitas terbaru</h3><ul class="ls">${act.map((x) => `<li><span class="dot"></span><div style="flex:1">${x.t}</div>${bd(x.s)}</li>`).join("") || '<li class="mu">Belum ada aktivitas.</li>'}</ul></div><div class="card"><h3>Pengumuman</h3><ul class="ls"><li><span class="dot"></span><div><b>Pembayaran gaji</b><br><small>Gaji periode berjalan dibayarkan setiap tanggal 25.</small></div></li><li><span class="dot"></span><div><b>${r === "Karyawan" ? "Presensi baru" : "Sistem presensi"}</b><br><small>${r === "Karyawan" ? "Check-in memakai lokasi dan foto selfie. Pastikan izin diaktifkan." : r === "Manajer" ? "Persetujuan cuti dan izin tim dapat diproses pada menu Persetujuan." : "Kelola data karyawan dan proses closing penggajian pada menu Kelola."}</small></div></li></ul></div></div></div>`;
};

function presensi(t) {
  if (S.user.role !== "Karyawan") {
    return toast("Hanya Karyawan yang dapat melakukan check-in dan check-out.");
  }
  const ik = t === "in",
    G = {},
    P = {};
  $("#modal").innerHTML =
    `<div class="ov"><div class="ck" data-s="1" role="dialog" aria-modal="true"><div class="ckh"><div><b>${ik ? "Check-in" : "Check-out"}</b><small id="cks">Langkah 1 dari 3 · Deteksi lokasi</small></div><button class="x2" onclick="closeM()" aria-label="Tutup">&times;</button></div><div class="stp"><i class="a"></i><i></i><i></i></div><div class="ckb">
 <div class="p1"><div class="radar"><i></i><i></i><i></i><div class="pn">${ic("pin").replace('width="18" height="18"', 'width="30" height="30"')}</div></div><div class="lt" id="ckl">Mencari lokasi…</div><p class="mu" id="ckd" style="margin:6px 0 0">Izinkan akses lokasi saat diminta browser.</p><div class="row" style="justify-content:center;margin-top:14px"><button class="btn ghost sm" id="ckr" hidden>Coba lagi</button><button class="btn ghost sm" id="cknl" hidden>Lanjut tanpa lokasi</button></div></div>
 <div class="p2"><div class="cam2"><video id="cv" autoplay playsinline muted></video><img id="cimg" alt="Hasil selfie" hidden><svg class="gd" viewBox="0 0 30 40" preserveAspectRatio="none"><path fill-rule="evenodd" fill="rgba(33,36,45,.5)" d="M0 0h30v40H0z M7 17.5a8 11.5 0 1 0 16 0a8 11.5 0 1 0-16 0z"/><ellipse cx="15" cy="17.5" rx="8" ry="11.5" fill="none" stroke="#A6B3E0" stroke-width=".35" stroke-dasharray="1 .8"/></svg><div class="cd" id="ccd"></div><div class="fl" id="cfl"></div></div><div class="cr"><button class="btn ghost" id="cretake" hidden>Ulangi</button><button class="shut" id="cshut" aria-label="Ambil foto"></button><button class="btn" id="csend" hidden>Kirim presensi</button></div><div id="cfb" class="mu" style="margin-top:8px">Posisikan wajah di dalam bingkai, lalu tekan tombol bulat.</div></div>
 <div class="p3"><svg class="okc" viewBox="0 0 84 84" fill="none" stroke="#2F7D5B" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"><circle cx="42" cy="42" r="36"/><path d="M26 43l11 11 21-23"/></svg><h2 id="ckdone"></h2><p class="mu" id="cksub" style="margin:6px 0 18px"></p><button class="btn" onclick="closeM()">Selesai</button></div></div></div></div>`;
  const set = (n) => {
    const c = $(".ck");
    if (!c) return;
    c.dataset.s = n;
    if (n === 2) {
      const v = $("#cv");
      if (v && v.play) v.play().catch(() => {});
    }
    [...document.querySelectorAll(".stp i")].forEach(
      (e, i) => (e.className = i < n ? "a" : ""),
    );
    $("#cks").textContent = [
      "",
      "Langkah 1 dari 3 · Deteksi lokasi",
      "Langkah 2 dari 3 · Foto selfie",
      "Selesai",
    ][n];
  };
  const fail = (m) => {
    if (!$(".radar")) return;
    $("#ckl").textContent = m;
    $("#ckd").textContent = "";
    $("#ckr").hidden = false;
    $("#cknl").hidden = !!S.set.geo;
    $(".radar").classList.add("err");
  };
  const show = (u) => {
    P.foto = u;
    $("#cimg").src = u;
    $("#cimg").hidden = false;
    $("#cv").hidden = true;
    $("#cshut").hidden = true;
    $("#cretake").hidden = false;
    $("#csend").hidden = false;
    $("#cfb").textContent = "Foto sudah siap. Kirim atau ulangi.";
  };
  const camMsg = (e) =>
    !window.isSecureContext
      ? "Kamera hanya bisa dibuka lewat HTTPS atau localhost."
      : e && e.name === "NotAllowedError"
        ? "Izin kamera ditolak. Klik ikon kamera di address bar, pilih Izinkan, lalu muat ulang halaman."
        : e && e.name === "NotFoundError"
          ? "Kamera tidak ditemukan di perangkat ini."
          : "Kamera tidak bisa dibuka. Pastikan tidak sedang dipakai aplikasi lain.";
  const nocam = (e) => {
    if (!$("#cfb")) return;
    $("#cfb").innerHTML =
      camMsg(e) +
      ' Anda bisa mengunggah foto selfie sebagai gantinya.<br><label class="btn ghost sm" style="cursor:pointer;margin-top:8px">Pilih foto<input type="file" accept="image/*" capture="user" hidden id="cf"></label>';
    $("#cshut").hidden = true;
    $("#cf").onchange = (e) => {
      const r = new FileReader();
      r.onload = () => show(r.result);
      r.readAsDataURL(e.target.files[0]);
    };
  };
  const cam = () => {
    if (!navigator.mediaDevices || !navigator.mediaDevices.getUserMedia)
      return nocam();
    navigator.mediaDevices
      .getUserMedia({
        video: {
          facingMode: "user",
        },
      })
      .then((m) => {
        if (!$("#cv")) {
          m.getTracks().forEach((x) => x.stop());
          return;
        }
        stream = m;
        $("#cv").srcObject = m;
      })
      .catch(nocam);
  };
  const loc = () => {
    $("#ckl").textContent = "Mencari lokasi…";
    $("#ckr").hidden = true;
    $("#cknl").hidden = true;
    $(".radar").classList.remove("err", "ok");
    if (!navigator.geolocation)
      return fail("Perangkat tidak mendukung lokasi.");
    navigator.geolocation.getCurrentPosition(
      (p) => {
        if (!$(".radar")) return;
        G.lat = p.coords.latitude;
        G.lng = p.coords.longitude;
        G.d = dist(G.lat, G.lng, OFF.lat, OFF.lng);
        if (S.set.geo && G.d > OFF.r)
          return fail(
            `Anda ${Math.round(G.d)} m dari kantor (maks. ${OFF.r} m). Presensi ditolak.`,
          );
        $(".radar").classList.add("ok");
        $("#ckl").textContent = "Lokasi terdeteksi";
        $("#ckd").textContent =
          `${G.lat.toFixed(5)}, ${G.lng.toFixed(5)} · ${Math.round(G.d)} m dari kantor`;
        setTimeout(() => {
          if ($(".ck")) set(2);
        }, 1000);
      },
      () =>
        fail(
          "Izin lokasi ditolak. Aktifkan lokasi di browser, lalu coba lagi.",
        ),
      {
        enableHighAccuracy: true,
        timeout: 12000,
      },
    );
  };
  $("#ckr").onclick = loc;
  $("#cknl").onclick = () => {
    set(2);
  };
  $("#cshut").onclick = () => {
    let n = 3;
    $("#cshut").disabled = true;
    const c = $("#ccd"),
      tk = () => {
        if (!$("#ccd")) return;
        if (n > 0) {
          c.textContent = n;
          c.classList.remove("pop");
          void c.offsetWidth;
          c.classList.add("pop");
          n--;
          setTimeout(tk, 800);
        } else {
          c.textContent = "";
          const v = $("#cv"),
            cv = document.createElement("canvas");
          cv.width = 320;
          cv.height = 240;
          cv.getContext("2d").drawImage(v, 0, 0, 320, 240);
          const f = $("#cfl");
          f.classList.add("go");
          setTimeout(() => f.classList.remove("go"), 450);
          show(cv.toDataURL("image/jpeg", 0.75));
          stopCam();
        }
      };
    tk();
  };
  $("#cretake").onclick = () => {
    P.foto = null;
    $("#cimg").hidden = true;
    $("#cv").hidden = false;
    $("#cshut").hidden = false;
    $("#cshut").disabled = false;
    $("#cretake").hidden = true;
    $("#csend").hidden = true;
    $("#cfb").textContent =
      "Posisikan wajah di dalam bingkai, lalu tekan tombol bulat.";
    cam();
  };
  $("#csend").onclick = async () => {
    const b = $("#csend");
    b.disabled = true;
    b.textContent = "Menyimpan…";
    const r = await api(
      ik ? "checkin" : "checkout",
      ik
        ? {
            foto: P.foto,
            lokasi: G.lat != null ? G.lat + "," + G.lng : "",
          }
        : {},
    );
    if (!r.ok) {
      toast(r.pesan || "Gagal menyimpan.");
      b.disabled = false;
      b.textContent = "Kirim presensi";
      return;
    }
    await sync();
    render();
    const a = att(S.user.nip, today());
    $("#ckdone").textContent = ik ? "Check-in berhasil" : "Check-out berhasil";
    $("#cksub").innerHTML =
      `${new Date().toTimeString().slice(0, 5)} WIB ${a ? bd(a.st) : ""}`;
    set(3);
  };
  cam();
  loc();
}
(async () => {
  if (await sync()) {
    await loadNotif();
    startNotifStream();
    S.anim = 1;
    render();
  }
})();

IC.bell = "M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9M13.73 21a2 2 0 0 1-3.46 0";
S.notifList = S.notifList || [];
S.notifOpen = false;
S.notifLastId = 0;
let notifES = null;
let notifPoll = null;

function escH(s) {
  return String(s || "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]);
}

function notifBtnHtml() {
  const list = S.notifList || [];
  const unread = list.filter((x) => !x.dibaca).length;
  return `<button type="button" class="notif-btn" onclick="toggleNotif(event)" aria-label="Log Notifikasi" aria-expanded="${!!S.notifOpen}">${ic("bell")}${unread ? `<span class="notif-count">${unread > 99 ? "99+" : unread}</span>` : ""}</button>${S.notifOpen ? notifPanelHtml(list, unread) : ""}`;
}

function notifPanelHtml(list, unread) {
  return `<div class="notif-panel" onclick="event.stopPropagation()"><div class="notif-hd"><b>Log Notifikasi</b>${unread ? `<button type="button" class="notif-readall" onclick="readAllNotif()">Tandai dibaca</button>` : ""}</div><div class="notif-list">${list.length ? list.map((n) => `<button type="button" class="notif-item ${n.dibaca ? "" : "unread"}" onclick="openNotif(${n.id})"><div class="notif-it-top"><b>${escH(n.judul)}</b><small>${escH(n.waktu || "")}</small></div><p>${escH(n.pesan)}</p></button>`).join("") : `<div class="notif-empty">Belum ada notifikasi.</div>`}</div></div>`;
}

function updateNotifUI() {
  const w = document.querySelector(".notif-wrap");
  if (w) w.innerHTML = notifBtnHtml();
}

function toggleNotif(ev) {
  if (ev) ev.stopPropagation();
  S.notifOpen = !S.notifOpen;
  updateNotifUI();
}

async function handleIncomingNotif(rows, notifyNew) {
  if (!rows || !rows.length) return;
  const prevLast = S.notifLastId || 0;
  const existing = new Set((S.notifList || []).map((x) => x.id));
  const fresh = rows.filter((x) => !existing.has(x.id));
  if (!fresh.length) return;
  S.notifList = [...fresh.sort((a, b) => b.id - a.id), ...(S.notifList || [])].slice(0, 50);
  S.notifLastId = Math.max(prevLast, ...fresh.map((x) => x.id || 0));
  updateNotifUI();
  if (notifyNew) {
    if (S.set && S.set.notif) {
      const last = fresh[0];
      toast(`${last.judul}: ${last.pesan}`);
    }
    await sync();
    if (!S.notifOpen && !document.querySelector(".ov")) {
      const ae = document.activeElement;
      if (!ae || !/^(INPUT|TEXTAREA|SELECT)$/.test(ae.tagName)) render();
    }
  }
}

async function loadNotif(notifyNew = false) {
  if (!S.user) return;
  const r = await api("notif");
  if (!r || !r.ok) return;
  if (!notifyNew) {
    S.notifList = r.items || [];
    S.notifLastId = S.notifList.reduce((m, x) => Math.max(m, x.id || 0), 0);
    updateNotifUI();
  } else {
    const fresh = (r.items || []).filter((x) => (x.id || 0) > (S.notifLastId || 0));
    await handleIncomingNotif(fresh, true);
  }
}

async function openNotif(id) {
  const item = (S.notifList || []).find((x) => x.id === id);
  S.notifOpen = false;
  if (item) {
    if (!item.dibaca) {
      item.dibaca = 1;
      api("notif_read", { id });
    }
    if (item.tab) S.pt = item.tab;
    go(item.page || "home");
  } else {
    updateNotifUI();
  }
}

async function readAllNotif() {
  (S.notifList || []).forEach((x) => (x.dibaca = 1));
  updateNotifUI();
  await api("notif_read", { all: true });
}

function stopNotifStream() {
  if (notifES) {
    notifES.close();
    notifES = null;
  }
  if (notifPoll) {
    clearInterval(notifPoll);
    notifPoll = null;
  }
}

function startNotifStream() {
  stopNotifStream();
  if (!S.user) return;
  notifPoll = setInterval(() => {
    if (S.user) loadNotif(true);
  }, 5000);
  if (typeof EventSource === "undefined") return;
  const connect = () => {
    if (!S.user) return;
    notifES = new EventSource("api.php?a=notif_stream&last=" + (S.notifLastId || 0));
    notifES.addEventListener("notif", async (ev) => {
      try {
        const rows = JSON.parse(ev.data || "[]");
        await handleIncomingNotif(rows, true);
      } catch (e) {}
    });
    notifES.onerror = () => {
      if (notifES && notifES.readyState === EventSource.CLOSED && S.user) {
        setTimeout(connect, 300);
      }
    };
  };
  connect();
}

document.addEventListener("click", (e) => {
  if (S.notifOpen && !e.target.closest(".notif-wrap")) {
    S.notifOpen = false;
    updateNotifUI();
  }
});
