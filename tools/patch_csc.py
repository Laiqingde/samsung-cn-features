# 给解码后的 cscfeature.xml 打国行开关。用法: patch_csc.py <明文xml> <输出xml>
import re, sys
s = open(sys.argv[1], encoding='utf-8').read()

# 把某项设为指定值；原文件没有这一项就加到 </FeatureSet> 前
def put(s, key, val):
    pat = re.compile(r'(<%s>)[^<]*(</%s>)' % (key, key))
    if pat.search(s):
        return pat.sub(lambda m: m.group(1) + val + m.group(2), s)
    i = s.rindex('</FeatureSet>')
    j = s.rfind('\n', 0, i) + 1
    return s[:j] + '    <%s>%s</%s>\n' % (key, val, key) + s[j:]

s = put(s, 'CscFeature_Calendar_EnableLocalHolidayDisplay', 'CHINA')      # 日历显示中国节假日
s = put(s, 'CscFeature_VoiceCall_ConfigRecording', 'RecordingAllowed')     # 通话录音
s = put(s, 'CscFeature_Contact_ConfigOpStyleVariation', 'CHC')             # 通话记录用国行归属地
open(sys.argv[2], 'w', encoding='utf-8').write(s)
