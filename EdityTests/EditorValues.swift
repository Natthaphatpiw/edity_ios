import Foundation

/// What the website's own functions print for W 1080, H 1920 (docs/EDITOR_FORMAT.md, appendix A). Fields not shown are neutral.
enum EditorValues {
    static let moves = #"""
    in 0.25 fade {"alpha":0.5781}
    in 0.25 pop {"alpha":0.75,"scale":0.8722}
    in 0.25 letter-pop {"letterPop":0.25}
    in 0.25 word-pop {"wordPop":0.25}
    in 0.25 wave {"wave":0.25}
    in 0.25 elastic {"scale":0.9159}
    in 0.25 stamp {"scale":1.1866,"blur":1.6228}
    in 0.25 scale-bounce {"scale":0.5781,"scaleX":1.12,"scaleY":0.916}
    in 0.25 tracking-in {"alpha":0.7227,"extraTracking":14.3438}
    in 0.25 rise-blur {"alpha":0.7516,"dy":52.65,"blur":5.9063}
    in 0.25 blur-in {"alpha":0.8094,"scale":1.0338,"blur":9.2813}
    in 0.25 typewriter {"reveal":0.25}
    in 0.25 slide-up {"alpha":0.5781,"dy":97.2}
    in 0.25 slide-down {"alpha":0.5781,"dy":-97.2}
    in 0.25 slide-left {"alpha":0.5781,"dx":113.9063}
    in 0.25 slide-right {"alpha":0.5781,"dx":-113.9063}
    in 0.25 zoom-in {"alpha":0.5781,"scale":0.8313}
    in 0.25 zoom-out {"alpha":0.5781,"scale":1.1687}
    in 0.25 bounce {"scale":1.2079}
    in 0.25 wipe {"wipe":0.5781}
    in 0.25 split-in {"alpha":0.8094,"split":0.5781}
    in 0.25 flip-in {"alpha":0.6,"dy":24.3,"scaleY":0.5781}
    in 0.25 swing {"rot":6.3033,"scale":0.9409}
    in 0.25 drop {"dy":-162}
    in 0.25 glitch-in {"alpha":0.55,"dx":-9.5617,"dy":-11.3445,"glitch":0.75}
    in 0.25 shake-in {"rot":-2.3865,"dx":-14.8917}
    in 0.6 fade {"alpha":0.936}
    in 0.6 pop {"scale":1.0695}
    in 0.6 letter-pop {"letterPop":0.6}
    in 0.6 word-pop {"wordPop":0.6}
    in 0.6 wave {"wave":0.6}
    in 0.6 elastic {"scale":0.9811}
    in 0.6 stamp {"scale":0.9726}
    in 0.6 scale-bounce {"scale":0.818,"scaleX":0.9624,"scaleY":1.0263}
    in 0.6 tracking-in {"extraTracking":2.176}
    in 0.6 rise-blur {"dy":7.9872,"blur":0.896}
    in 0.6 blur-in {"scale":1.0051,"blur":1.408}
    in 0.6 typewriter {"reveal":0.6}
    in 0.6 slide-up {"alpha":0.936,"dy":14.7456}
    in 0.6 slide-down {"alpha":0.936,"dy":-14.7456}
    in 0.6 slide-left {"alpha":0.936,"dx":17.28}
    in 0.6 slide-right {"alpha":0.936,"dx":-17.28}
    in 0.6 zoom-in {"alpha":0.936,"scale":0.9744}
    in 0.6 zoom-out {"alpha":0.936,"scale":1.0256}
    in 0.6 bounce {"scale":0.88}
    in 0.6 wipe {"wipe":0.936}
    in 0.6 split-in {"split":0.936}
    in 0.6 flip-in {"dy":3.6864,"scaleY":0.936}
    in 0.6 swing {"rot":-0.9516,"scale":0.991}
    in 0.6 drop {"dy":-69.888}
    in 0.6 glitch-in {"dx":-4.769,"dy":-6.0105,"glitch":0.4}
    in 0.6 shake-in {}
    out 0.25 fade {"alpha":0.5781}
    out 0.25 pop {"alpha":0.75,"scale":0.7891}
    out 0.25 letter-pop {"alpha":0.5781}
    out 0.25 word-pop {"alpha":0.5781}
    out 0.25 wave {"alpha":0.5781}
    out 0.25 elastic {"scale":0.7469}
    out 0.25 stamp {"alpha":0.5781,"scale":1.2109}
    out 0.25 scale-bounce {"alpha":0.5781,"scale":0.7469}
    out 0.25 tracking-in {"alpha":0.5781,"extraTracking":7.5938}
    out 0.25 rise-blur {"alpha":0.7516,"dy":-52.65,"blur":5.9063}
    out 0.25 blur-in {"alpha":0.8094,"blur":9.2813}
    out 0.25 typewriter {"alpha":0.5781}
    out 0.25 slide-up {"alpha":0.5781,"dy":-97.2}
    out 0.25 slide-down {"alpha":0.5781,"dy":97.2}
    out 0.25 slide-left {"alpha":0.5781,"dx":-113.9063}
    out 0.25 slide-right {"alpha":0.5781,"dx":113.9063}
    out 0.25 zoom-in {"alpha":0.5781,"scale":0.8313}
    out 0.25 zoom-out {"alpha":0.5781,"scale":1.1687}
    out 0.25 bounce {"scale":1.2079}
    out 0.25 wipe {"wipe":0.5781}
    out 0.25 split-in {"alpha":0.8094,"split":0.5781}
    out 0.25 flip-in {"alpha":0.6,"dy":-24.3,"scaleY":0.5781}
    out 0.25 swing {"alpha":0.5781,"rot":5.9063}
    out 0.25 drop {"alpha":0.5781,"dy":64.8}
    out 0.25 glitch-in {"alpha":0.5781,"dx":6.0087}
    out 0.25 shake-in {"rot":-2.3865,"dx":-14.8917}
    out 0.6 fade {"alpha":0.936}
    out 0.6 pop {"scale":0.968}
    out 0.6 letter-pop {"alpha":0.936}
    out 0.6 word-pop {"alpha":0.936}
    out 0.6 wave {"alpha":0.936}
    out 0.6 elastic {"scale":0.9616}
    out 0.6 stamp {"alpha":0.936,"scale":1.032}
    out 0.6 scale-bounce {"alpha":0.936,"scale":0.9616}
    out 0.6 tracking-in {"alpha":0.936,"extraTracking":1.152}
    out 0.6 rise-blur {"dy":-7.9872,"blur":0.896}
    out 0.6 blur-in {"blur":1.408}
    out 0.6 typewriter {"alpha":0.936}
    out 0.6 slide-up {"alpha":0.936,"dy":-14.7456}
    out 0.6 slide-down {"alpha":0.936,"dy":14.7456}
    out 0.6 slide-left {"alpha":0.936,"dx":-17.28}
    out 0.6 slide-right {"alpha":0.936,"dx":17.28}
    out 0.6 zoom-in {"alpha":0.936,"scale":0.9744}
    out 0.6 zoom-out {"alpha":0.936,"scale":1.0256}
    out 0.6 bounce {"scale":0.88}
    out 0.6 wipe {"wipe":0.936}
    out 0.6 split-in {"split":0.936}
    out 0.6 flip-in {"dy":-3.6864,"scaleY":0.936}
    out 0.6 swing {"alpha":0.936,"rot":0.896}
    out 0.6 drop {"alpha":0.936,"dy":9.8304}
    out 0.6 glitch-in {"alpha":0.936,"dx":2.9646}
    out 0.6 shake-in {}
    transitions
    0.25 fade {"alpha":0.0625}
    0.25 dip-black {"dark":0.9375}
    0.25 flash {"flash":0.5625}
    0.25 zoom {"scale":1.1477,"blur":10.5}
    0.25 slide-left {"dx":455.625}
    0.25 slide-up {"dy":810}
    0.25 whip {"dx":227.8125,"blur":19.5}
    0.25 blur {"blur":22.5}
    0.6 fade {"alpha":0.744}
    0.6 dip-black {"dark":0.256}
    0.6 flash {"flash":0.16}
    0.6 zoom {"scale":1.0224,"blur":5.6}
    0.6 slide-left {"dx":69.12}
    0.6 slide-up {"dy":122.88}
    0.6 whip {"dx":34.56,"blur":10.4}
    0.6 blur {"blur":12}
    motion lt=1.3 defaults
    float {"dy":-9.1814}
    sway {"rot":-3.0942}
    pulse {"scale":1.02}
    heartbeat {"scale":1.024}
    wiggle {"rot":-1.8492,"dx":1.009}
    jitter {"rot":0.143,"dx":-0.1759,"dy":1.5445}
    spin {"rot":16.848}
    """#
}
