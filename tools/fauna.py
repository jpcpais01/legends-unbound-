"""Publish the round, articulated creatures as a separate casting."""
from pathlib import Path
from goldsmith import store
import nightjaw
import imp
import emberwing
import briar
import lepidoptera
import gryphon
import navigator
import vulpine
import nightpost
import cantor
import guides

def figures():
    return [nightjaw.model(),imp.model(),emberwing.model(),briar.model(),lepidoptera.spinner(),lepidoptera.weaver(),gryphon.model(),navigator.model(),vulpine.model(),
            *[nightpost.model(i) for i in range(3)],cantor.model(),*[guides.model(i) for i in range(3)]]

if __name__=="__main__":
    store(Path(__file__).resolve().parents[1]/'art'/'fauna.folio',figures())
