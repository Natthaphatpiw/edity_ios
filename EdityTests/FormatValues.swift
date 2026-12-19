/// What the website's formulas give for the project format of 2026-12-19 (docs/EDITOR_FORMAT.md 2.4 and 2.6). Worked out from the document itself,
/// outside the app, and the same in the Android tests.
enum FormatValues {
    /// each graph at p = 0, 0.1, 0.25, 0.5, 0.75, 0.9, 1; a curve of one's own at the five in between
    static let graphs = """
    linear 0.0000 0.1000 0.2500 0.5000 0.7500 0.9000 1.0000
    in 0.0000 0.0010 0.0156 0.1250 0.4219 0.7290 1.0000
    out 0.0000 0.2710 0.5781 0.8750 0.9844 0.9990 1.0000
    in-out 0.0000 0.0040 0.0625 0.5000 0.9375 0.9960 1.0000
    sine-in 0.0000 0.0123 0.0761 0.2929 0.6173 0.8436 1.0000
    sine-out 0.0000 0.1564 0.3827 0.7071 0.9239 0.9877 1.0000
    sine-in-out 0.0000 0.0245 0.1464 0.5000 0.8536 0.9755 1.0000
    quad-in 0.0000 0.0100 0.0625 0.2500 0.5625 0.8100 1.0000
    quad-out 0.0000 0.1900 0.4375 0.7500 0.9375 0.9900 1.0000
    quad-in-out 0.0000 0.0200 0.1250 0.5000 0.8750 0.9800 1.0000
    expo-in 0.0000 0.0020 0.0055 0.0312 0.1768 0.5000 1.0000
    expo-out 0.0000 0.5000 0.8232 0.9688 0.9945 0.9980 1.0000
    expo-in-out 0.0000 0.0020 0.0156 0.5000 0.9844 0.9980 1.0000
    back-in 0.0000 -0.0143 -0.0641 -0.0877 0.1826 0.5912 1.0000
    back-out 0.0000 0.4088 0.8174 1.0877 1.0641 1.0143 1.0000
    back-in-out 0.0000 -0.0375 -0.0997 0.5000 1.0997 1.0375 1.0000
    bounce-out 0.0000 0.0756 0.4727 0.7656 0.9727 0.9881 1.0000
    elastic-out 0.0000 1.2500 0.9116 1.0156 1.0055 0.9980 1.0000
    custom [0.42, 0, 0.58, 1] 0.0197 0.1292 0.5000 0.8708 0.9803
    custom [0.3, -0.4, 0.6, 1.6] -0.0513 0.1113 0.6603 1.0722 1.0998
    custom [0.9, 0.1, 0.1, 0.9] 0.0153 0.0609 0.5000 0.9391 0.9847
    """

    /// The two layers of a cut at W = 1080, H = 1920, turning around the middle: progress, type, "both" with a clip going out or "alone" without,
    /// then what is drawn, in order. `a` goes out, `b` comes in, `fill` covers the frame. Fields not shown are neutral.
    static let cuts = """
    0.25 fade both ; a {} ; b {"alpha":0.0625}
    0.25 blur both ; a {"blur":7.5} ; b {"alpha":0.0625,"blur":22.5}
    0.25 dip-black both ; a {} ; fill {"white":0,"alpha":0.5}
    0.25 dip-white both ; a {} ; fill {"white":1,"alpha":0.5}
    0.25 slide-left both ; a {"dx":-624.375} ; b {"dx":455.625}
    0.25 slide-right both ; a {"dx":624.375} ; b {"dx":-455.625}
    0.25 slide-up both ; a {"dy":-1110.0} ; b {"dy":810.0}
    0.25 slide-down both ; a {"dy":1110.0} ; b {"dy":-810.0}
    0.25 whip both ; a {"dx":-67.5,"blur":18.3848} ; b {"dx":1012.5,"blur":18.3848}
    0.25 zoom both ; a {"scale":1.0188,"blur":9.8995} ; b {"scale":0.7891,"alpha":0.375,"blur":9.8995}
    0.25 zoom-out both ; b {"scale":1.5063,"blur":9.8995} ; a {"scale":0.9922,"alpha":1.0,"blur":9.8995}
    0.25 spin both ; a {"rot":1.4062,"scale":1.0125,"blur":8.4853} ; b {"rot":-37.9688,"scale":1.3375,"alpha":0.125,"blur":8.4853}
    0.25 wipe-left both ; a {} ; b {"x":1012.5,"y":0.0,"w":67.5,"h":1920.0}
    0.25 wipe-right both ; a {} ; b {"x":0.0,"y":0.0,"w":67.5,"h":1920.0}
    0.25 wipe-up both ; a {} ; b {"x":0.0,"y":1800.0,"w":1080.0,"h":120.0}
    0.25 wipe-down both ; a {} ; b {"x":0.0,"y":0.0,"w":1080.0,"h":120.0}
    0.25 circle both ; a {} ; b {"cx":540.0,"cy":960.0,"r":68.8408}
    0.25 flash both ; a {} ; fill {"white":1,"alpha":0.6944}
    0.25 shake both ; a {"dx":-2.0087,"dy":2.8183,"scale":1.0566,"blur":7.0711}
    0.6 fade both ; a {} ; b {"alpha":0.744}
    0.6 blur both ; a {"blur":18.0} ; b {"alpha":0.744,"blur":12.0}
    0.6 dip-black both ; b {} ; fill {"white":0,"alpha":0.968}
    0.6 dip-white both ; b {} ; fill {"white":1,"alpha":0.968}
    0.6 slide-left both ; a {"dx":-1010.88} ; b {"dx":69.12}
    0.6 slide-right both ; a {"dx":1010.88} ; b {"dx":-69.12}
    0.6 slide-up both ; a {"dy":-1797.12} ; b {"dy":122.88}
    0.6 slide-down both ; a {"dy":1797.12} ; b {"dy":-122.88}
    0.6 whip both ; a {"dx":-803.52,"blur":24.7275} ; b {"dx":276.48,"blur":24.7275}
    0.6 zoom both ; a {"scale":1.2592,"blur":13.3148} ; b {"scale":0.968,"alpha":1.0,"blur":13.3148}
    0.6 zoom-out both ; b {"scale":1.0768,"blur":13.3148} ; a {"scale":0.892,"alpha":0.625,"blur":13.3148}
    0.6 spin both ; a {"rot":19.44,"scale":1.1728,"blur":11.4127} ; b {"rot":-5.76,"scale":1.0512,"blur":11.4127}
    0.6 wipe-left both ; a {} ; b {"x":276.48,"y":0.0,"w":803.52,"h":1920.0}
    0.6 wipe-right both ; a {} ; b {"x":0.0,"y":0.0,"w":803.52,"h":1920.0}
    0.6 wipe-up both ; a {} ; b {"x":0.0,"y":491.52,"w":1080.0,"h":1428.48}
    0.6 wipe-down both ; a {} ; b {"x":0.0,"y":0.0,"w":1080.0,"h":1428.48}
    0.6 circle both ; a {} ; b {"cx":540.0,"cy":960.0,"r":819.4815}
    0.6 flash both ; b {} ; fill {"white":1,"alpha":0.3265}
    0.6 shake both ; b {"dx":-26.0096,"dy":35.3892,"scale":1.0761,"blur":9.5106}
    0.25 fade alone ; b {"alpha":0.0625}
    0.25 blur alone ; b {"blur":22.5}
    0.25 dip-black alone ; b {} ; fill {"white":0,"alpha":0.9375}
    0.25 dip-white alone ; b {} ; fill {"white":1,"alpha":0.9375}
    0.25 whip alone ; b {"dx":227.8125,"blur":19.5}
    0.25 zoom alone ; b {"scale":1.1477,"blur":10.5}
    0.25 zoom-out alone ; b {"scale":0.8734,"alpha":0.0625}
    0.25 spin alone ; b {"rot":-37.9688,"scale":1.3375,"alpha":0.0625,"blur":8.4853}
    0.25 flash alone ; b {} ; fill {"white":1,"alpha":0.5625}
    0.6 fade alone ; b {"alpha":0.744}
    0.6 blur alone ; b {"blur":12.0}
    0.6 dip-black alone ; b {} ; fill {"white":0,"alpha":0.256}
    0.6 dip-white alone ; b {} ; fill {"white":1,"alpha":0.256}
    0.6 whip alone ; b {"dx":34.56,"blur":10.4}
    0.6 zoom alone ; b {"scale":1.0224,"blur":5.6}
    0.6 zoom-out alone ; b {"scale":0.9808,"alpha":0.744}
    0.6 spin alone ; b {"rot":-5.76,"scale":1.0512,"alpha":0.744,"blur":11.4127}
    0.6 flash alone ; b {} ; fill {"white":1,"alpha":0.16}
    """

    /// Saved by the website's own editor functions: a curve of its own on a key, an elastic graph, a circle transition, sound taken out of a video as a voice, and music that gives way to it.
    static let webProject = ###"{"id":"prj_initial","name":"เว็บ 2026-12-19","aspectRatio":"9:16","fps":30,"background":"#000000","tracks":[{"id":"trk_main","kind":"video","name":"วิดีโอหลัก","muted":false,"hidden":false,"locked":false},{"id":"trk_audio","kind":"audio","name":"เสียง","muted":false,"hidden":false,"locked":false},{"id":"trk_0f2803c8","kind":"audio","name":"เสียง 2","muted":false,"hidden":false,"locked":false}],"clips":[{"id":"clp_a","type":"image","assetId":"ast_red","name":"แดง.png","start":0,"duration":1,"transform":{"x":0.5,"y":0.5,"scale":1,"rotation":0,"opacity":1},"fit":"cover","filter":{"preset":"none","brightness":1,"contrast":1,"saturation":1,"temperature":0,"blur":0,"vignette":0},"trackId":"trk_main"},{"id":"clp_b","type":"image","assetId":"ast_blue","name":"น้ำเงิน.png","start":1,"duration":2,"transform":{"x":0.5,"y":0.5,"scale":1,"rotation":0,"opacity":1},"fit":"cover","filter":{"preset":"none","brightness":1,"contrast":1,"saturation":1,"temperature":0,"blur":0,"vignette":0},"trackId":"trk_main","transition":{"type":"circle","duration":0.8},"keys":{"scale":[{"t":0,"v":1,"ease":"custom","curve":[0.3,-0.4,0.6,1.6]},{"t":1.5,"v":1.4}],"x":[{"t":0,"v":0.5,"ease":"elastic-out"},{"t":1.5,"v":0.6}]}},{"id":"clp_voice","type":"audio","assetId":"ast_film","name":"คลิป.mp4","start":0.5,"duration":1,"trimStart":0,"speed":1,"volume":1,"muted":false,"fadeIn":0,"fadeOut":0,"role":"voice","trackId":"trk_audio"},{"id":"clp_music","type":"audio","assetId":"ast_film","name":"คลิป.mp4","start":0,"duration":1,"trimStart":1,"speed":1,"volume":0.5,"muted":false,"fadeIn":0,"fadeOut":0,"role":"music","duck":true,"trackId":"trk_0f2803c8"}],"assets":[{"id":"ast_red","kind":"image","name":"แดง.png","url":"data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAEklEQVR4nGP4z8CAFWEXHbQSACj/P8Fu7N9hAAAAAElFTkSuQmCC","duration":0,"width":8,"height":8,"source":"upload"},{"id":"ast_blue","kind":"image","name":"น้ำเงิน.png","url":"data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAgAAAAICAIAAABLbSncAAAAEElEQVR4nGNgYPiPAw0pCQCpcD/BFMrqcwAAAABJRU5ErkJggg==","duration":0,"width":8,"height":8,"source":"upload"},{"id":"ast_film","kind":"video","name":"คลิป.mp4","url":"","duration":2,"width":180,"height":320,"hasAudio":true,"source":"upload"}]}"###
}
